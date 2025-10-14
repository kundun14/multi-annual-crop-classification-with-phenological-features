library(terra)
library(sf)
library(ncdf4)
library(tidyverse)

#######
####### READ FILES
#######

folder_path <-"D:/S2_CLOUD_ANALYSIS/251007_S2_AOI"
tif_files <- list.files(folder_path, pattern = "\\.tif$", full.names = TRUE)
raster_list <- lapply(tif_files, rast)

#######
####### DATES
#######

dates <- tif_files %>%
  basename() %>%
  str_remove("^s2_") %>%
  str_remove("\\.tif$") %>%
  as.Date(format = "%Y-%m-%d")

#######
####### PROCESING RAW
#######

process_s2 <- function(file) {
  r <- rast(file)
  
  # ---- Scale only reflectance bands ----
  r[["B2"]] <- r[["B2"]] * 0.0001
  r[["B3"]] <- r[["B3"]] * 0.0001
  r[["B4"]] <- r[["B4"]] * 0.0001
  r[["B5"]] <- r[["B5"]] * 0.0001
  r[["B6"]] <- r[["B6"]] * 0.0001
  r[["B8"]] <- r[["B8"]] * 0.0001
  
  # ---- NDVI ----
  ndvi <- (r[["B8"]] - r[["B4"]]) / (r[["B8"]] + r[["B4"]])
  names(ndvi) <- "NDVI"
  
  # ---- Corrected EVI ----
  evi <- 2.5 * (r[["B8"]] - r[["B4"]]) /
    (r[["B8"]] + 6 * r[["B4"]] - 7.5 * r[["B2"]] + 1)
  evi <- clamp(evi, -1, 1)  # terra-safe way to limit values
  names(evi) <- "EVI"
  
  # ---- Other indices (optional) ----
  # gli <- ((r[["B3"]] - r[["B4"]]) + (r[["B3"]] - r[["B2"]])) /
  #         (2 * r[["B3"]] + r[["B4"]] + r[["B2"]])
  # names(gli) <- "GLI"
  #
  # savi <- (r[["B8"]] - r[["B4"]]) * 1.5 / (r[["B8"]] + r[["B4"]] + 0.5)
  # names(savi) <- "SAVI"
  #
  # ndvi_re <- (r[["B8"]] - r[["B5"]]) / (r[["B8"]] + r[["B5"]])
  # names(ndvi_re) <- "NDVIre"
  #
  # ndre2 <- (r[["B6"]] - r[["B5"]]) / (r[["B6"]] + r[["B5"]])
  # names(ndre2) <- "NDRE2"
  
  # ---- Cloud & Shadow Probability ----
  prob <- r[["probability"]]
  names(prob) <- "probability"
  
  cs_cdf <- r[["cs_cdf"]]
  names(cs_cdf) <- "cs_cdf"
  
  # ---- Return list of rasters ----
  list(
    ndvi = ndvi,
    evi = evi,
    # gli = gli,
    # savi = savi,
    # ndvi_re = ndvi_re,
    # ndre2 = ndre2,
    prob = prob,
    cs_cdf = cs_cdf
  )
}


results <- lapply(tif_files, process_s2)

ndvi_stack <- rast(lapply(results, function(x) x$ndvi))
evi_stack <- rast(lapply(results, function(x) x$evi))
prob_stack <- rast(lapply(results, function(x) x$prob))
cs_cdf_stack <- rast(lapply(results, function(x) x$cs_cdf))


s2_cube <- terra::sds(ndvi_stack,
                      evi_stack,
                      prob_stack,
                      cs_cdf_stack
                      )

time(s2_cube) <- dates
names(s2_cube) <- c("NDVI", "EVI", "cloud_probability", "cs_cdf")

writeCDF(s2_cube,
         filename =  "D:/S2_CLOUD_ANALYSIS/s2_cube.nc", 
         overwrite=TRUE)







