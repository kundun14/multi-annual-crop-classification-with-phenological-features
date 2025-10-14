

library(sf)
library(signal)
library(zoo)
library(stringr)
library(lubridate)
library(tidyverse)
library(nanoparquet)
library(gslnls)


s2_list <- readRDS("D:/S2_CLOUD_ANALYSIS/output/s2_list.rds")


######
###### GAUSS MODELING
######


process_ndvi_gaussian <- function(df) {
  
  # Step 1. Interpolate missing NDVI values
  df <- df %>%
    mutate(
      # Interpolate all missing NDVI values (fill entire series)
      ndvi_interp = na.approx(median_ndvi, x = as.numeric(date), na.rm = FALSE),
      ndvi_interp = zoo::na.locf(ndvi_interp, na.rm = FALSE),      # fill leading NAs
      ndvi_interp = zoo::na.locf(ndvi_interp, fromLast = TRUE),    # fill trailing NAs
      
      # Create time variable in months
      time_m = as.numeric(difftime(date, min(date), units = "days")) / 30
    )
  
  
  ####
  #### SGOLAY FUN
  ####
  
  
  # Step 2. Apply Savitzky–Golay smoothing
  # n = window length (odd), p = polynomial order
  df$ndvi_smooth <- sgolayfilt(df$ndvi_interp, p = 3, n = 7)
  
  
  ####
  #### GAUSS
  ####
  
  
  # Step 3. Fit Gaussian model to smoothed NDVI
  model <- gsl_nls(
    fn = ndvi_smooth ~ Amplitude * exp(-0.5 * ((time_m - Mean) / SD)^2),
    data = df,
    start = c(Amplitude = 0.1, Mean = 2, SD = 1),
    lower = c(Amplitude = 0, Mean = 1, SD = 1),
    upper = c(Amplitude = 1, Mean = 6, SD = 3)
  )
  
  # Step 4. Extract coefficients and fitted values
  coeffs <- coefficients(model)
  df$fitted_ndvi <- predict(model)
  df$gauss_amplitude <- coeffs["Amplitude"]
  df$gauss_mean <- coeffs["Mean"]
  df$gauss_sd <- coeffs["SD"]
  df$fitted_ndvi <-  predict(model)
  
  return(df)
}


ndvi_processed_list <- list()

for (i in 1:nrow(s2_list)) {
  u_id_current <- s2_list$u_id[i]
  crop_current <- s2_list$crop[i]
  ndvi_df <- s2_list$median_ndvi[[i]]
  
  processed_df <- process_ndvi_gaussian(ndvi_df)
  
  processed_df$u_id <- u_id_current
  processed_df$crop <- crop_current
  
  ndvi_processed_list[[u_id_current]] <- processed_df
}


#####
##### SUMMARY
#####


ndvi_all <- bind_rows(ndvi_processed_list)

ndvi_summary <- ndvi_all %>%
  group_by(u_id, crop) %>%
  summarise(
    gauss_amplitude = mean(gauss_amplitude, na.rm = TRUE),
    gauss_mean = mean(gauss_mean, na.rm = TRUE),
    gauss_sd = mean(gauss_sd, na.rm = TRUE),
    .groups = "drop"
  )


#####
##### R2
#####


r2_results <- ndvi_all %>%
  group_by(u_id) %>%
  summarise(
    r2 = cor(median_ndvi, fitted_ndvi, use = "complete.obs")^2,
    .groups = "drop"
  )


r2_results <- r2_results %>%
  mutate(label = paste0("R² = ", round(r2, 2)))


#####
##### SAVE
#####

ndvi_final <- ndvi_summary %>%
  left_join(r2_results, by = "u_id")



write.csv(ndvi_final, 'D:/gauss_parameteres_r2_results.csv')













