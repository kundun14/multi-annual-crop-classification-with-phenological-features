library(terra)
library(sf)
library(ncdf4)
library(tidyverse)
library(lubridate)

source("D:/S2_CLOUD_ANALYSIS/extract_fun.R")

############
############ CUBES
############


s2_cube_msked <- terra::sds("D:/S2_CLOUD_ANALYSIS/s2_masked_cube.nc")

########################
########################  EXTRACT
########################


fields <- st_read("D:/S2_CLOUD_ANALYSIS/output/fields_in_buf_q20_sci5.gpkg")


############
############ S2 TS
############

s2_long <- extract_all_time_series(
  cube = s2_cube_msked,
  polygons = fields,
  fun = "median"
) %>% dplyr::select(!median_quality_mask)


############
############ DROP BAD FIELDS S2
############


bad_fields <- read.csv("D:/S2_CLOUD_ANALYSIS/output/clearsky_gaps_per_field.csv")

bad_fields_to_drop <- bad_fields %>% 
  filter(max_gap > 90) %>% 
  select(u_id) %>% 
  pull()
# max_gap THERSHOLD 90
s2_long <- s2_long %>%
  dplyr::filter(!u_id %in% bad_fields_to_drop)
s1_long <- s1_long %>%
  dplyr::filter(!u_id %in% bad_fields_to_drop)

############
############ TIME SERIES PER SEASON
############

s2_long_trim <- s2_long %>%
  mutate(year_class = str_remove(u_id, "^[^_]+_")) %>%
  mutate(
    month = month(date),
    season_type = ifelse(grepl("_", year_class), "inter", "intra"),
    # extract years from year_class
    start_year = as.integer(sub("_.*", "", year_class)),
    end_year   = ifelse(season_type == "inter",
                        as.integer(sub(".*_", "", year_class)),
                        start_year)
  ) %>%
  filter(
    (season_type == "inter" &
       ((month >= 8 & year(date) == start_year) |  # Aug–Dec of start_year
          (month <= 5 & year(date) == end_year))) | # Jan–May of end_year
      # intra-year: month within May–Sep of start_year
      (season_type == "intra" & month >= 5 & month <= 9 & year(date) == start_year)
  ) %>%
  select(-season_type, -start_year, -end_year)


####
#### DROP FILEDS WITH LESS THN 7 POINTS IN TIME 
####

s2_long_trim_7mt <- s2_long_trim %>%
  group_by(u_id) %>%
  filter(sum(!is.na(median_ndvi)) > 7) %>%
  ungroup()


#### 
#### ADD CROPS
####

fields_crop <- fields %>%
  st_drop_geometry() %>%
  select(u_id, CROP)
s2_long_crop <- s2_long_trim_7mt %>%
  left_join(fields_crop, by = "u_id")

#### 
#### TO LISTS
####

glimpse(s2_long_trim_7mt)


s2_list <- s2_long_crop %>%
  group_by(u_id, CROP) %>%      # group by polygon and crop
  summarise(
    median_ndvi = list(data.frame(date = date, median_ndvi = median_ndvi)),
    median_evi  = list(data.frame(date = date, median_evi  = median_evi)),
    year_class = first(year_class),
    .groups = "drop"
  ) %>%
  rowwise() %>%
  mutate(
    crop = CROP
  ) %>%
  select(-CROP) 


saveRDS(s2_list, "D:/S2_CLOUD_ANALYSIS/output/s2_list.rds")



