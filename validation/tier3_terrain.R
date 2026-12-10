# Prepare the two real terrains of Tier 3 as GeoTIFFs with a NoData margin.
# Rimini: legacy LiDAR DTM (EPSG:3857, copied from the archive) reprojected to
# EPSG:32633 at 2 m. EA Test 5: 10 m valley DEM (British National Grid).
source("validation/tier3_common.R")
Sys.setenv(GDAL_PAM_ENABLED = "NO")   # never write .aux.xml next to sources
terr <- file.path(t3_dir, "terrain")

# Reading...
t5 <- terra::rast("/mnt/ssd2tb/rgeoproc/validation/ea_benchmark/data/Test5 dataset 2010/Test5DEM.asc")
terra::crs(t5) <- "EPSG:27700"
rim <- terra::rast(file.path(terr, "rimini_2m.tif"))   # gdalwarp output, see VALIDATION.md

# Processing... (one NoData cell around the grid, so every open edge is a sink)
pad <- function(r) terra::extend(r, 1)
t5 <- pad(terra::trim(t5, padding = 2))
rim <- pad(terra::trim(rim, padding = 2))

# Writing...
terra::writeRaster(t5, file.path(terr, "ea_test5_10m.tif"), overwrite = TRUE, NAflag = -9999)
terra::writeRaster(rim, file.path(terr, "rimini_2m_pad.tif"), overwrite = TRUE, NAflag = -9999)
for (f in c("ea_test5_10m.tif", "rimini_2m_pad.tif")) {
  r <- terra::rast(file.path(terr, f))
  cat(f, ":", terra::nrow(r), "x", terra::ncol(r), "cells,", sum(!is.na(terra::values(r))), "valid\n")
}
