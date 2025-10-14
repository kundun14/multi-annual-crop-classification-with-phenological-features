
library(tidyverse)
library(tuneRanger)
library(mlr)
library(caret)
library(themis)

data <- read.csv("D:/S2_CLOUD_ANALYSIS/gauss_parameteres_r2_results.csv")

####
#### TUNE RF 
####

data <- data %>%
  dplyr::select(-c(X, u_id,r2,label)) %>%
  dplyr::mutate(
    crop = factor(crop)) 


####
#### DATA AUGMENTATION 
####

# https://www.rdocumentation.org/packages/themis/versions/1.0.2/topics/smotenc


data_augm <- smotenc(data,
                     var = 'crop',
                     k = 5,
                     over_ratio = 1)
colnames(data_augm) <- make.names(colnames(data_augm))

####
#### TUNING
####


data_task = makeClassifTask(data = data_augm,
                                     target = "crop")
model = tuneRanger(data_task,
                   measure = list(mlr::acc)
                                 )

params <- model$recommended.pars


####
#### CONF MATRIX
####


train_indices <- createDataPartition(data$crop, 
                                     p = 0.7, list = FALSE)

train_data <- data[train_indices, ]
test_data <- data[-train_indices, ]

mod <- ranger(crop ~ .,
              data = train_data,
              num.trees = 1000,
              mtry = params$mtry,
              min.node.size = params$min.node.size,
              sample.fraction = params$sample.fraction)

predictions <- predict(mod, 
                       data = test_data)$predictions

conf_matrix <- confusionMatrix(predictions,
                               test_data$crop)

f1_scores <- conf_matrix$byClass[, "F1"]
print(f1_scores)
print(conf_matrix)

saveRDS(mod,
        file = 'D:/error_model.rds')


######
###### Refit on full dataset
######


full_mod <- ranger(crop ~ .,
                   data = data,          
                   num.trees = 1000,
                   mtry = params$mtry,
                   min.node.size = params$min.node.size,
                   sample.fraction = params$sample.fraction)


saveRDS(full_mod, file = 'D:/full_rf_model.rds')


