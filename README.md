# rgeoproc

File-to-file geoprocessing utilities for large raster, vector and NetCDF datasets in R.

rgeoproc collects helpers for the routine steps of geospatial pipelines (clipping, aligning, reprojecting, mosaicking, rasterising, zonal statistics, NetCDF time handling) on files that may not fit in memory. Raster work is delegated to GDAL through `sf::gdal_utils()` and to `terra`, both of which stream data block by block. Every function reads from disk and writes to disk, returns the output path invisibly, writes compressed GeoTIFFs by default, and refuses to overwrite an existing file unless `overwrite = TRUE`.

## Installation

```r
# install.packages("remotes")
remotes::install_github("artessen/rgeoproc")
```

Required: R >= 4.1 with `sf` and `terra` (GDAL >= 3, PROJ, GEOS). Optional packages are only needed by the functions that use them: `exactextractr` (zonal statistics), `ncdf4` and `CFtime` (NetCDF writing and CF calendars), `gstat` and `automap` (interpolation), `rgrass` plus GRASS GIS >= 8 (watersheds, contour interpolation), `soiltexture` (Green-Ampt parameters), `ape` (Moran's I). The CDO command-line tool is needed by `nc_zonal_stats_cdo()` only.

## Functions

| Family | Functions |
|---|---|
| Raster, GDAL | `raster_compress`, `raster_assign_crs`, `raster_reproject`, `raster_align`, `raster_rescale`, `raster_mosaic`, `raster_to_xyz` |
| Raster, terra | `raster_clip`, `raster_calc`, `raster_overlay`, `raster_reclassify`, `raster_rasterize`, `raster_fill_gaps`, `raster_value_to_nodata`, `raster_nodata_to_value`, `raster_mask_binary`, `raster_polygonize`, `raster_tiles`, `raster_centroids`, `raster_grid` |
| Raster, GRASS GIS | `raster_watershed`, `raster_from_contours` |
| Interpolation | `interp_points_to_raster`, `interp_raster_to_points` |
| Vector | `vector_zonal_stats`, `vector_fix_geometry`, `vector_fill_missing`, `vector_ring`, `vector_reproject` |
| NetCDF | `nc_time`, `nc_clip`, `nc_zonal_stats`, `nc_zonal_stats_cdo`, `nc_aggregate_time`, `nc_stations_to_grid`, `griddata_to_nc` |
| Hazard | `hazard_depth_velocity`, `soil_green_ampt` |
| Helpers | `gdal_co` (default GeoTIFF creation options) |

## Example

```r
library(rgeoproc)

# Clip a large DEM to a catchment, masking cells outside the polygon
raster_clip("dem.tif", "catchment.gpkg", "dem_catchment.tif", crop_to_cutline = TRUE)

# Put a population grid on the DEM grid, preserving the total population
raster_align("population.tif", ref = "dem_catchment.tif", output = "pop_aligned.tif",
             method = "sum", normalised_sum = TRUE)

# Monthly mean precipitation per region from a NetCDF time series
nc_zonal_stats("regions.gpkg", "pr_monthly.nc", output = "pr_regions.csv", fun = "mean")
```

## Migrating from R_raster

rgeoproc replaces the R_raster script collection. The legacy names (`fRasterClip()`, `fVectorZonalStats()`, `nctime_get()` and the rest) still work as deprecated wrappers that warn once per session and will be removed in 0.2.0; `?rgeoproc-deprecated` maps each one to its replacement. Behaviour changes and bugs fixed in the port are listed in [PORTING.md](PORTING.md), and functions not yet ported in [ROADMAP.md](ROADMAP.md).

## Development and local copies

GitHub (`main` on https://github.com/artessen/rgeoproc) is the single source of truth. Work happens in one development clone, where code is edited, tested (`devtools::test()`, `R CMD check`) and committed, then pushed. Any other local copy, such as a backup mirror on an archive disk, is a read-only clone that is only ever updated with `git pull --ff-only` right after a push, and is never edited or pushed from. A refused fast-forward means a mirror was edited by mistake and must be inspected before anything is discarded. Machine-specific paths and commands are kept in an untracked local note, not in this repository.

## Licence

MIT, see [LICENSE.md](LICENSE.md).
