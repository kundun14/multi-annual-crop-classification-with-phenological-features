# 🛰️ Can a History of Crop Rotations Improve the Prediction of Soil Organic Carbon in the Andes?

**Integrating machine learning multi-annual crop classification as a proxy of soil management**

**Preprint:** [bioRxiv DOI: xxxxxxx](https://www.biorxiv.org/)

---

## 🌱 Overview

Soil organic carbon (SOC) is a key indicator of soil health and ecosystem functioning. In the northern highlands of Peru, SOC levels are under threat from cropland expansion and management changes.  
This project integrates **remote sensing, field sampling, and farmer survey data** to evaluate whether **multi-year crop rotation histories** can improve SOC prediction through machine learning.

A multi-annual cropland classification model based on **Sentinel-2 NDVI time series (2022–2024)** was developed using field data from **534 parcels** and **189 soil samples**.  
Using phenological Gaussian fitting and Random Forest modeling, crop rotation frequencies were quantified and tested as predictors of SOC.

**Key findings (summary):**
- Crop rotation history significantly improved SOC prediction (R² up to 0.63).  
- Fallow frequency was the most important rotation-related predictor.  
- Models excluding rotation data showed reduced accuracy (R² ≈ 0.52–0.53).  
- SOC spatial patterns reflected differences in land use intensity and management.

---

## 📂 Repository Structure

```
DTVERSE/
├── code/
│   ├── 01_s2_gee_download.ipynb   # Google Earth Engine script to download Sentinel-2 imagery
│   ├── 02_s2_cube.R               # Build and preprocess the Sentinel-2 time series data cube
│   ├── 03_s2_zonal.R              # Extract zonal NDVI statistics per field polygon
│   ├── 04_gauss_fitting.R         # Fit Gaussian models to NDVI time series to derive phenological metrics
│   ├── 05_anova_gauss_features.R  # Perform ANOVA and feature selection of phenological parameters
│   ├── 06_rf_ranger.R             # Train Random Forest models to classify crops and predict SOC
│   └── utils/                     # Helper functions for time series processing and visualization
│
├── dataset/                       # (Externally hosted on Zotero repository)
│
└── figures/
    ├── fig_1_s2_workflow.png      # Sentinel-2 processing workflow diagram
    ├── fig_2_field_characterization.png  # Field statistics and SOC sampling overview
    ├── fig_3_gauss_fitting.png    # Gaussian NDVI fitting and phenological parameter extraction
```

---

## 🧰 Requirements

This project was developed in **R ≥ 4.2**.  
Install the required libraries using:

```r
install.packages(c("terra", "sf", "ncdf4", "tidyverse"))
```

Optional (for Sentinel-2 download and analysis):
- Google Earth Engine Python API
- Jupyter Notebook

---

## 🧮 Workflow Summary

1. **Sentinel-2 data acquisition** — via GEE (script `01_s2_gee_download.ipynb`)
2. **Time series cube construction** — prepare multi-temporal NDVI (`02_s2_cube.R`)
3. **Zonal NDVI extraction** — link imagery with field polygons (`03_s2_zonal.R`)
4. **Gaussian fitting** — extract phenological parameters (`04_gauss_fitting.R`)
5. **Feature analysis** — evaluate crop-type differences (`05_anova_gauss_features.R`)
6. **Modeling and prediction** — predict SOC using Random Forest (`06_rf_ranger.R`)

---

## 🧩 Figures

**Figure 1. Sentinel-2 Processing Workflow**  
![Sentinel 2 workflow](figures/fig_1_s2_workflow.png)

**Figure 2. Field Characterization**  
Characterization of farmers’ parcels assessed in the study area.  
(A) Number of fields per cropland type and season (main and secondary).  
(B) Field size distribution of parcels where SOC was measured.  
![Field characterization](figures/fig_2_field_characterization.png)

**Figure 3. Gaussian NDVI Fitting Example**  
![Gaussian NDVI fitting](figures/fig_3_gauss_fitting.png)

---

## 👥 Authors

**Marcelo Bueno** — *Conceptualization, Data Curation, Formal Analysis*  
**Hildo Loayza** — *Supervision, Methodology, Validation*

---

## 📜 License

Released under the **MIT License**.  
You are free to reuse, modify, and distribute this work with proper attribution.

---

## 🙌 Acknowledgments

This research was funded by the Sustainable Farming CGIAR Science Program and the Deutsche Gesellschaft für Internationale Zusammenarbeit (GIZ) through the fund for the promotion of innovation in agriculture (i4Ag), Agreement 543 N◦: 81275993; and as part of the CGIAR Initiative on Excellence in Agronomy, now integrated into the CGIAR Sustainable Farming Science Program. CGIAR research is supported by contributions to the CGIAR Trust Fund. CGIAR is a global research partnership for a food-secure future dedicated to transforming food, land, and water systems in a climate crisis.
