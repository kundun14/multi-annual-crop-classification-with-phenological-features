

library(terra)          
library(exactextractr)  
library(dplyr)          
library(tidyr)          

# 
# 
# extract_all_time_series <- function(cube, polygons, vars = NULL, id_col = "u_id", fun = "median") {
#   # If no specific variables are given, extract all
#   if (is.null(vars)) {
#     vars <- names(cube)
#   }
#   
#   results_list <- list()
#   
#   for (v in vars) {
#     message("\n========== Processing variable: ", v, " ==========")
#     
#     # --- Select variable ---
#     r_var <- cube[[v]]
#     
#     # --- Assign time names ---
#     dates <- terra::time(r_var)
#     names(r_var) <- as.character(dates)
#     
#     # --- Perform extraction ---
#     df_extract <- exactextractr::exact_extract(
#       r_var,
#       polygons[id_col],
#       fun = fun,
#       append_cols = TRUE,
#       force_df = TRUE
#     )
#     
#     # --- Rename date columns ---
#     colnames(df_extract)[-1] <- paste0(fun, ".", v, "_", dates)
#     
#     # --- Reshape to long format ---
#     df_long <- df_extract %>%
#       tidyr::pivot_longer(
#         cols = -all_of(id_col),
#         names_to = "date",
#         values_to = paste0(fun, "_", tolower(v))
#       ) %>%
#       dplyr::mutate(
#         date = as.Date(gsub(paste0(fun, "\\.", v, "_"), "", date)),
#         variable = v
#       )
#     
#     results_list[[v]] <- df_long
#   }
#   
#   # Combine all variables
#   combined_df <- dplyr::bind_rows(results_list)
#   
#   return(combined_df)
# }

extract_all_time_series <- function(cube, polygons, vars = NULL, id_col = "u_id", fun = "median") {
  if (is.null(vars)) {
    vars <- names(cube)
  }
  
  results_list <- list()
  
  for (v in vars) {
    message("\n========== Processing variable: ", v, " ==========")
    r_var <- cube[[v]]
    
    dates <- terra::time(r_var)
    names(r_var) <- as.character(dates)
    
    df_extract <- exactextractr::exact_extract(
      r_var,
      polygons[id_col],
      fun = fun,
      append_cols = TRUE,
      force_df = TRUE
    )
    
    colnames(df_extract)[-1] <- paste0(fun, ".", v, "_", dates)
    
    df_long <- df_extract %>%
      tidyr::pivot_longer(
        cols = -all_of(id_col),
        names_to = "date",
        values_to = paste0(fun, "_", tolower(v))
      ) %>%
      dplyr::mutate(
        date = as.Date(gsub(paste0(fun, "\\.", v, "_"), "", date))
      )
    
    results_list[[v]] <- df_long
  }
  
  # Merge all variables side-by-side by (u_id, date)
  combined_df <- Reduce(function(x, y) dplyr::full_join(x, y, by = c(id_col, "date")), results_list)
  
  return(combined_df)
}


######
######
######


# fields <- st_read("D:/S2_CLOUD_ANALYSIS/output/fields_in_buf_q20_sci5.gpkg")
# 
# s2_cube_msked <- terra::sds("D:/S2_CLOUD_ANALYSIS/s2_masked_cube.nc")
# 
# dates <- time(s2_cube_msked)
# names(s2_cube_msked) 
# 
# ndvi <- s2_cube_msked$NDVI
# evi <- s2_cube_msked$EVI
# quality_mask <- s2_cube_msked$quality_mask 
# 
# 
# cube_long <- extract_all_time_series(
#   cube = s2_cube_msked,
#   polygons = fields,
#   fun = "median"
# )
# 
# 
# 
# 
# 
# ndvi_check <- cube_long %>%
#   filter(u_id == "2_2021_2022", variable == "NDVI") %>%
#   select(u_id, date, median_ndvi) %>%
#   arrange(date)
# 
# glimpse(ndvi_check)
# 


