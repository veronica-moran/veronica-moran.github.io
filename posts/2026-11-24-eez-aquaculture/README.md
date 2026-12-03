# Mapping Bivalve Aquaculture Suitability Along the U.S. West Coast

## Purpose

This repository contains a spatial analysis of suitable aquaculture habitat within the U.S. West Coast Exclusive Economic Zone (EEZ). Sea surface temperature and bathymetry data were used to identify and compare suitable habitat for oysters (Crassostrea spp.) and Pacific calico scallops (Argopecten ventricosus). A reproducible function was developed to calculate and map suitable habitat area based on species-specific temperature and depth requirements.

The completed analysis can be viewed on my blog: [Ocean Cultivation: Farming of the Future?](https://veronica-moran.github.io/posts/2026-11-24-eez-aquaculture/).

## Data

**Data Access**

Species-specific temperature and depth suitability ranges were obtained from [SeaLifeBase](https://www.sealifebase.org/).

Exclusive Economic Zone boundaries were obtained from [Marine Regions](https://www.marineregions.org/eez.php).

Bathymetry data were obtained from the [General Bathymetric Chart of the Oceans (GEBCO)](https://www.gebco.net/data-products/gridded-bathymetry-data).

Annual average sea surface temperature rasters for 2008–2012 were obtained from [NOAA's 5km Daily Global Satellite Sea Surface Temperature Anomaly v3.1](https://coralreefwatch.noaa.gov/product/5km/index_5km_ssta.php).

**Data Organization**

```
project/
├── README.md
├── index.qmd
├── references.bib
├── .gitignore
├── farm.jpg
├── oyster_bottom.jpg
├── oyster_farm.jpeg
└── data/                         # Local only (not on GitHub)
    ├── EEZ boundary data
    ├── Bathymetry raster
    └── Sea surface temperature rasters (2008–2012)
```

**Libraries**

```r
library(sf)
library(terra)
library(tidyverse)
library(tmap)
library(here)
library(gt)
```

**Project Variables**

- Sea surface temperature (°C)
- Bathymetry (m)
- EEZ region ID
- Suitable habitat area (km²)
- Percent of total suitable habitat area

**Species Suitability Ranges**

| Species | Minimum SST (°C) | Maximum SST (°C) | Minimum Depth (m) | Maximum Depth (m) |
|---|---:|---:|---:|---:|
| Oysters | 11 | 30 | -70 | 0 |
| Pacific calico scallop | 11 | 28.5 | -180 | 0 |

**EEZ Regions**

- Washington
- Oregon
- Northern California
- Central California
- Southern California

**Data Cleaning**

Sea surface temperature rasters were reprojected to match the bathymetry coordinate reference system (CRS), averaged across 2008–2012, and converted from Kelvin to degrees Celsius. The bathymetry raster was cropped and resampled to match the sea surface temperature raster's extent, resolution, and alignment. EEZ polygons were rasterized by region ID, and raster cell area was calculated in square kilometers and masked to EEZ boundaries.

**Analysis Workflow**

A function was developed to identify suitable aquaculture habitat based on species-specific temperature and depth ranges. Sea surface temperature and bathymetry rasters were reclassified into suitable and unsuitable cells and combined using map algebra. Suitable cells were multiplied by cell area, summed by EEZ region, and joined with the EEZ shapefile to produce maps and summary tables.


## Author

Veronica Moran

Master of Environmental Data Science (MEDS), UC Santa Barbara

## References

[1] NOAA Fisheries. (n.d.). *Aquaculture*. National Oceanic and Atmospheric Administration. https://www.fisheries.noaa.gov/topic/aquaculture

[2] National Centers for Coastal Ocean Science. (2021, October 19). *Aquaculture opportunity areas for federal waters of the United States Exclusive Economic Zone*. National Oceanic and Atmospheric Administration. https://coastalscience.noaa.gov/project/aquaculture-opportunity-areas-for-federal-waters-of-the-united-states-exclusive-economic-zone/

[3] Gentry, R. R., Froehlich, H. E., Grimm, D., Kareiva, P., Parke, M., Rust, M., Gaines, S. D., & Halpern, B. S. (2017). Mapping the global potential for marine aquaculture. *Nature Ecology & Evolution, 1*, 1317–1324. https://doi.org/10.1038/s41559-017-0257-9

[4] National Oceanic and Atmospheric Administration. (2026, September 23). *What is the EEZ?* National Ocean Service. https://oceanservice.noaa.gov/facts/eez.html

[6] Ferriss, B. E., Conway-Cranos, L. L., Sanderson, B. L., & Hoberecht, L. (2019). Bivalve aquaculture and eelgrass: A global meta-analysis. *Aquaculture, 498*, 254–262. https://doi.org/10.1016/j.aquaculture.2018.08.046

[7] Bath, G. E., Price, C. A., Riley, K. L., & Morris, J. A., Jr. (2023). A global review of protected species interactions with marine aquaculture. *Reviews in Aquaculture, 15*(4), 1686–1719. https://doi.org/10.1111/raq.12811

[8] Palomares, M. L. D., & Pauly, D. (2024). *SeaLifeBase*. https://www.sealifebase.org/

[9] Huo, Y., Pritzl, J., & Drawbridge, M. (2026). Effect of stocking rate on growth of Pacific calico scallop (Argopecten ventricosus) spat in land-based downweller and upweller nursery systems. *Fishes, 11*, 428.

[10] NOAA Fisheries. (2026, April 13). *Pacific oyster*. National Oceanic and Atmospheric Administration. https://www.fisheries.noaa.gov/species/pacific-oyster

[11] Li, Q., Jiang, G., Guo, X., & Thiyagarajan, V. (2026). Oyster aquaculture. In *Genetic breeding and aquaculture of shellfish* (pp. 303–324). Academic Press. https://doi.org/10.1016/B978-0-443-33606-5.00023-0

[12] NOAA Fisheries. *Understanding shellfish aquaculture*. https://www.fisheries.noaa.gov/insight/understanding-shellfish-aquaculture