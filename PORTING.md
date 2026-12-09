# Porting notes: R_raster to rgeoproc 0.1.0

This file records how the R_raster scripts were ported: dependency changes, intentional behaviour changes, bugs found and fixed, and open questions. The name mapping is in `?rgeoproc-deprecated`.

## Dependencies replaced

The scripts depended on packages that have been archived on CRAN and no longer install on current R: `gdalUtils`, `rgdal`, `rgeos`, `rgrass7` and `cleangeo`. They also used `raster` and `sp`, now superseded. In rgeoproc, GDAL utilities run through `sf::gdal_utils()` (no GDAL command-line tools or Python needed), raster algebra uses `terra`, vector work uses `sf`, and GRASS is called through `rgrass`. CF time decoding uses `CFtime` instead of `PCICt`, which has been archived on CRAN. `fasterize`, `ncmeta`, `zoo`, `doParallel` and `foreach` were dropped. `raster_fill_gaps()` and `raster_overlay()` no longer need GRASS at all.

## Conventions applied to every function

- snake_case names grouped by family (`raster_`, `vector_`, `nc_`, `interp_`), and snake_case arguments: `input`, `output`, `ref`, `polygons`, `layer`, `overwrite`, `verbose`, `gdal_options`, `ncores`.
- No `library()`, `source()` or `setwd()` calls inside functions, and no temporary files in the working directory: temporary files go to `tempdir()` and are removed on exit.
- Outputs are never overwritten unless `overwrite = TRUE` (the legacy wrappers pass `overwrite = TRUE` to keep the old behaviour).
- Output paths are built with `tools::file_path_sans_ext()` rather than `sub(".tif", ...)`, whose unescaped dot matched any character.
- Every function returns its output path (or result table) invisibly.

## Behaviour changes

| Function | Change |
|---|---|
| `raster_align` (was `fRasterCompatible`) | No longer overwrites the input when `output` is missing (default `<input>_aligned.tif`). When the input already matches `ref`, it is copied to `output` instead of writing nothing. |
| `raster_clip` | The clip window is snapped outwards to whole input cells and no `-tap` is used, so the output is exactly on the input grid (the legacy `-tap` could shift grids not aligned to multiples of the resolution). The `tiles` option was removed: GDAL warping is already multi-threaded. |
| `raster_rasterize` | Merges `fRasterize` (GDAL) and `fFasterize` (fasterize) into one `terra::rasterize()` call with the same cell-centre rule. |
| `raster_fill_gaps` (was `fRasterFillNulls`) | Re-implemented with `terra::focal()` (inverse-distance-squared weights, circular window) instead of GRASS `r.fill.stats`. Same algorithm and defaults, values can differ slightly. |
| `raster_overlay` | Uses `terra::merge(first = TRUE)` instead of GRASS `r.patch`. Inputs on a different grid now raise an error unless `align = TRUE`. |
| `raster_polygonize`, `raster_mask_binary` | Vector output defaults to GeoPackage. |
| `raster_watershed` | Outputs GeoPackages named `<dem>_catchments.gpkg`, `<dem>_streams.gpkg`, `<dem>_catchment_<i>.gpkg`, `<dem>_streams_<i>.gpkg` (was Shapefiles). |
| `raster_from_contours` | New `res` argument: the legacy function relied on whatever resolution the GRASS region happened to have. With `ref`, the GRASS region is set to the reference grid directly. |
| `vector_fix_geometry` | Uses `sf::st_make_valid()` instead of `cleangeo` and GRASS `v.clean.ogr`. |
| `vector_reproject` | Output format follows the output extension (the legacy function wrote GeoPackage content into a `.shp` name). |
| `nc_aggregate_time` (was `fNetCDFtoRasterAggregate`) | Missing values are ignored (`na.rm = TRUE`) instead of being set to zero, which biased means and minima. Reads the grid with `terra` instead of rebuilding it from points, and keeps the file's CRS (the legacy version forced WGS84). |
| `nc_zonal_stats` | Column names are the decoded time stamps; the legacy `zoo::as.yearmon()` names assumed monthly data and produced duplicate names for daily data. |
| `nc_time` (was `nctime_get`) | Returns a character vector (the legacy alias still returns a one-column matrix). Fails on `months since` or `years since` units instead of silently returning the origin date. New `time_name` argument. |
| `nc_stations_to_grid` | Coordinates are written at cell centres. The legacy version wrote `seq(xmin, xmax, length.out = n)`, i.e. cell edges with a spacing of extent/(n-1), shifting the grid. |
| `griddata_to_nc` | CF-compliant units (`degrees_east`, `degrees_north`) and `standard_name = "time"`. The variable description goes to `long_name` rather than to `standard_name`, which CF reserves for names from its standard table. |
| `hazard_depth_velocity` | Vectorised, and accepts rasters. Identical classes to the scalar legacy function (checked in the tests on a dense depth-velocity grid). |
| `soil_green_ampt` | The silt class takes the silt loam parameters instead of the sand ones (see Open questions). Stops with a message when the inputs look like fractions (0 to 1). The legacy header said 0 to 1 but the code rounds to integers and forces the sum to 100, so it only worked with percentages. |

## Bugs found in the legacy scripts

- `fRasterReproject`: the `method` argument was ignored (`r = "bilinear"` was hard-coded).
- `fRasterCalculator`: called `fRasterNullToValue()` with four arguments where it accepts three, so `updateNoData = TRUE` failed.
- `fRasterFromContourLines`: referenced an undefined `rasterClip` during clean-up, and called `fRasterCompatible(rasterReference, rasterOutput)` with the arguments swapped, which would have overwritten the reference raster.
- `fRasterMask`: `--calc="A/A"` divides by zero on cells with value 0, so valid zero cells were lost.
- `fRasterFillNulls`: the method list contained the typo `"meadian"`, so `method = "median"` printed an error message (but then ran).
- `fRasterReclassify`: hard-coded, user-specific temporary directory, deleted recursively at the end.
- `fRasterMosaic`, `fRasterNullFromValue`: wrote `GDAL_tmp.vrt` into the working directory, so two parallel calls collided.
- `fRasterTiles`, `fRasterClip(tiles = TRUE)`: listed every `*_tile.tif` in the working directory, picking up tiles from other rasters.
- `fVectorFillInMissingData`: looped forever when a polygon had no valued neighbour (e.g. an island), and the Shapefile branch passed `write_sf()` arguments in the wrong order.
- `fVectorZonalStats`: multi-column results (e.g. several quantiles) were flattened into one vector; the `vWeights` documentation described a vector where `exact_extract()` expects a raster.
- `fNetCDFClip`: failed when `feature` was not given (`sFile[feature, ]` on a missing argument).
- `fRasterOverlay`: compared a 4-element extent with `!=` inside `if()`, which errors on R >= 4.2.

## Open questions for the author

- `soil_green_ampt()` parameter table. The legacy header gives conductivity in mm/s, but the values (e.g. 11.78 for sand, 0.03 for clay) match the texture-class conductivities in cm/h commonly attributed to Rawls et al. (1983), and `psi` is labelled "soil porosity" although the values (4.95 to 31.63) are suction heads in cm. The docs now say "conductivity" and "suction head" and point to cm/h and cm, pending a check against the source (TODO-verify units and the Rawls et al. 1983 reference). Separately, the silt (`Si`) class carried exactly the sand values (11.78, 4.95, 0.417) in R_raster, a placeholder since Rawls et al. give no separate silt class. Resolved in 0.1.0: silt now takes the silt loam values (0.65, 16.68, 0.486), which lowers the conductivity assigned to silt cells by a factor of about 18.
- `hazard_depth_velocity()` reference. The legacy header cites McLuckie, Babister, Smith and Thomson, "Updating national guidance on best practice flood risk management", without a year or venue. The docs give the Floodplain Management Australia conference as venue (TODO-verify year and venue).
