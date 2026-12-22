# rgeoproc

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25186238.svg)](https://doi.org/10.5281/zenodo.25186238)

File-to-file geoprocessing utilities for large raster, vector and NetCDF
datasets in R.

rgeoproc collects helpers for the routine steps of geospatial pipelines
(clipping, aligning, reprojecting, mosaicking, rasterising, zonal
statistics, NetCDF time handling) on files that may not fit in memory.
Raster work is delegated to GDAL through
[`sf::gdal_utils()`](https://r-spatial.github.io/sf/reference/gdal_utils.html)
and to `terra`, both of which stream data block by block. Every function
reads from disk and writes to disk, returns the output path invisibly,
writes compressed GeoTIFFs by default, and refuses to overwrite an
existing file unless `overwrite = TRUE`.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("artessen/rgeoproc")
```

Required: R \>= 4.1 with `sf` and `terra` (GDAL \>= 3, PROJ, GEOS).
Optional packages are only needed by the functions that use them:
`exactextractr` (zonal statistics), `ncdf4` and `CFtime` (NetCDF writing
and CF calendars), `lmom` and `extRemes` (GEV fitting), `gstat` and
`automap` (interpolation), `rgrass` plus GRASS GIS \>= 8 (watersheds,
depressions, surface-water flooding, contour interpolation),
`soiltexture` (Green-Ampt parameters), `ape` (Moran’s I). The CDO
command-line tool is needed by
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)
only.

Documentation: <https://artessen.github.io/rgeoproc/> (reference and the
“Getting started” vignette).

## Functions

| Family | Functions |
|----|----|
| Raster, GDAL | `raster_compress`, `raster_assign_crs`, `raster_reproject`, `raster_align`, `raster_rescale`, `raster_mosaic`, `raster_to_xyz`, `raster_from_wms` |
| Raster, terra | `raster_clip`, `raster_calc`, `raster_overlay`, `raster_reclassify`, `raster_rasterize`, `raster_fill_gaps`, `raster_value_to_nodata`, `raster_nodata_to_value`, `raster_mask_binary`, `raster_polygonize`, `raster_tiles`, `raster_centroids`, `raster_grid` |
| Raster, GRASS GIS | `raster_watershed`, `raster_from_contours`, `raster_depressions`, `hazard_pluvial_flood` (steady state) |
| Interpolation | `interp_points_to_raster`, `interp_raster_to_points` |
| Vector | `vector_zonal_stats`, `vector_fix_geometry`, `vector_fill_missing`, `vector_ring`, `vector_reproject`, `vector_line_density` |
| NetCDF | `nc_time`, `nc_clip`, `nc_zonal_stats`, `nc_zonal_stats_cdo`, `nc_aggregate_time`, `nc_block_maxima`, `nc_stations_to_grid`, `griddata_to_nc` |
| Extremes and risk | `raster_return_levels`, `hazard_damage_wind`, `risk_ead` |
| Hazard | `hazard_depth_velocity`, `soil_green_ampt` |
| Helpers | `gdal_co` (default GeoTIFF creation options) |

## Function reference

A short description of every exported function, grouped as in the table
above. The full arguments, defaults, references and examples are in the
help pages
([`?raster_clip`](https://artessen.github.io/rgeoproc/reference/raster_clip.md))
and on the [reference
site](https://artessen.github.io/rgeoproc/reference/).

### Raster, GDAL

- [`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md):
  rewrites a raster as a compressed GeoTIFF (DEFLATE by default).
  Values, grid and CRS are unchanged.
- [`raster_assign_crs()`](https://artessen.github.io/rgeoproc/reference/raster_assign_crs.md):
  overwrites the CRS metadata of a raster without transforming it, to
  fix a missing or wrong CRS. Edits the header in place when `gdal_edit`
  is available, otherwise rewrites the file.
- [`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md):
  warps a raster to a new CRS with `gdalwarp`.
- [`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md):
  reprojects and resamples a raster to exactly the CRS, extent and
  resolution of a reference raster, so the two can be combined cell by
  cell. A raster that already matches is copied unchanged.
- [`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md):
  multiplies the cell size by a scale factor while keeping extent and
  CRS (`scale = 2` halves the number of rows and columns).
- [`raster_mosaic()`](https://artessen.github.io/rgeoproc/reference/raster_mosaic.md):
  mosaics several rasters into one GeoTIFF through a virtual mosaic.
  Where inputs overlap, the last one listed wins.
- [`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md):
  writes one line per cell with the cell-centre coordinates and the
  value, as XYZ or CSV.
- [`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md):
  downloads one layer of an OGC Web Map Service over a bounding box as a
  GeoTIFF, fetched in tiles so large areas work. The terms of use of
  each service apply.

### Raster, terra

- [`raster_clip()`](https://artessen.github.io/rgeoproc/reference/raster_clip.md):
  cuts a raster to the bounding box of a polygon layer and optionally
  masks the cells outside the polygons. The window is snapped to whole
  cells, so there is no resampling.
- [`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md):
  conditional calculator that applies `A <operator> value` (or a
  replacement) to the cells satisfying `A <condition> threshold`,
  optionally only inside polygons.
- [`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md):
  combines rasters in order of priority, each cell taking the value of
  the first raster that has data there (as GRASS `r.patch`).
- [`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md):
  maps value ranges or single values to new values with
  [`terra::classify()`](https://rspatial.github.io/terra/reference/classify.html).
- [`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md):
  burns a constant or an attribute of a vector layer onto the grid of a
  reference raster.
- [`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md):
  fills NoData gaps from valid cells within a growing circular window,
  without modifying valid cells. A terra re-implementation of the GRASS
  `r.fill.stats` approach.
- [`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md):
  sets cells equal to a given value to NoData and declares that value as
  the NoData flag.
- [`raster_nodata_to_value()`](https://artessen.github.io/rgeoproc/reference/raster_nodata_to_value.md):
  replaces every NoData cell by a value.
- [`raster_mask_binary()`](https://artessen.github.io/rgeoproc/reference/raster_mask_binary.md):
  writes a Byte mask that is 1 where the raster has data and 0
  elsewhere, optionally also as polygons.
- [`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md):
  converts connected groups of cells with the same value into polygons,
  skipping NoData.
- [`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md):
  splits a raster into `nx` by `ny` tiles of nearly equal size.
- [`raster_centroids()`](https://artessen.github.io/rgeoproc/reference/raster_centroids.md):
  extracts cell centres as points, optionally with the cell values and
  without NoData cells.
- [`raster_grid()`](https://artessen.github.io/rgeoproc/reference/raster_grid.md):
  extracts the cell grid as polygons, optionally with values and with
  adjacent equal cells dissolved.

### Raster, GRASS GIS

These need `rgrass` and GRASS GIS \>= 8.

- [`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md):
  runs `r.watershed` on a DEM and writes catchments (polygons) and
  streams (lines). With `points`, also delineates the upstream catchment
  of each point.
- [`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md):
  interpolates a DEM from contour lines with `v.surf.rst` (regularised
  spline with tension).
- [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md):
  fills the depressions of a DEM with `r.fill.dir` and returns the fill
  depth, a static “bathtub” screening of where runoff ponds and how deep
  it gets before spilling. Optionally returns the total storage volume.
- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md):
  routes a sustained rainfall excess rate over a DEM with the SIMWE
  model (`r.sim.water`) until steady state and writes the equilibrium
  depth, discharge and derived velocity. It answers “how deep and fast
  does surface water get if this rate lasts long enough”, not “what
  happens during this storm”. Closed depressions have no steady state:
  read the results outside them and use
  [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md)
  inside them. Validation against reference models is in progress (see
  `VALIDATION.md`).

### Interpolation

- [`interp_points_to_raster()`](https://artessen.github.io/rgeoproc/reference/interp_points_to_raster.md):
  interpolates a point attribute onto a regular grid by nearest
  neighbour, inverse distance weighting or automatic (ordinary or
  universal) kriging.
- [`interp_raster_to_points()`](https://artessen.github.io/rgeoproc/reference/interp_raster_to_points.md):
  estimates the raster value at each point by the same methods, using
  valid cell centres as data. Crop the raster first when kriging, which
  scales poorly with the number of cells.

### Vector

- [`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md):
  summarises the raster cells covered by each polygon with
  `exactextractr`, weighting partial cells by their covered fraction,
  and writes the polygons with the result attached.
- [`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md):
  reports invalid geometries and repairs them with
  [`sf::st_make_valid()`](https://r-spatial.github.io/sf/reference/valid.html).
- [`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md):
  iteratively fills missing attribute values from a summary of the
  neighbouring polygons. Polygons with no valued neighbour
  (e.g. islands) stay missing and trigger a warning.
- [`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md):
  returns, for each polygon, the band between its boundary and its
  buffer at a given distance, keeping attributes.
- [`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md):
  transforms a vector file to a new CRS with `ogr2ogr`, streaming
  features rather than loading them.
- [`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md):
  rasterises a line layer (roads, rivers, power lines) as total line
  length per cell or as density per km².

### NetCDF

- [`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md):
  decodes the CF time axis to ISO 8601 strings with `CFtime`, honouring
  every CF calendar (including `noleap` and `360_day`) and absolute axes
  such as `"day as %Y%m%d.%f"`.
- [`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md):
  crops a gridded NetCDF variable to the bounding box of a polygon
  layer, by default masks cells outside the polygons, and writes
  compressed NetCDF-4. The grid must be regular.
- [`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md):
  summarises every polygon at every time step with `exactextractr`
  (partial cells weighted by covered fraction) and writes a CSV and a
  GeoPackage. Accepts several files on the same grid, stacked in order.
- [`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md):
  masks a NetCDF variable to the union of the polygons and computes one
  CDO field statistic per time step, area-weighted on lon-lat grids.
  Needs the `cdo` command-line tool.
- [`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md):
  summarises a variable over a time window (e.g. the maximum or the 99th
  percentile) for each file, writing a GeoTIFF and optionally a point
  layer. Missing values are ignored rather than set to zero.
- [`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md):
  aggregates a gridded time series into one layer per calendar year or
  month (maxima, minima, sums or means), from the decoded CF time axis.
  Incomplete blocks are kept, so drop them before fitting extremes.
- [`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md):
  converts a station-indexed NetCDF time series to a regular grid,
  averaging stations that fall in the same cell.
- [`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md):
  writes a `climate4R` grid object (lon, lat, time) to a CF NetCDF-4
  file.

### Extremes and risk

- [`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md):
  fits a stationary GEV distribution to the block maxima of every cell
  and writes one return-level raster per return period plus a
  diagnostics raster. Processing is block-wise, so global grids need no
  tiling.
- [`hazard_damage_wind()`](https://artessen.github.io/rgeoproc/reference/hazard_damage_wind.md):
  converts wind speed into a damage fraction with the sigmoid impact
  function of Emanuel (2011), optionally multiplied by exposure. The
  default thresholds are the uncalibrated global defaults of Eberenz et
  al. (2021) for 1-minute sustained wind, which vary strongly between
  regions.
- [`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md):
  integrates return-period damage layers over annual exceedance
  probability, cell by cell, with the trapezoidal rule to give expected
  annual damage. No curve is fitted, and the tail treatment must be
  reported with the result.

### Hazard

- [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md):
  classifies flood depth and velocity into the six hazard classes (H1 to
  H6) of the Australian combined flood hazard curves, from vectors or
  rasters.
- [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md):
  classifies clay, sand and silt rasters into USDA texture classes and
  writes the Green-Ampt hydraulic conductivity, suction head and
  effective porosity of Rawls et al. (1983).

### Helpers

- [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md):
  the default GeoTIFF creation options (DEFLATE, BigTIFF-safe,
  multi-threaded) used by every function that writes a raster. Limit
  threads with `options(rgeoproc.threads = 2)`.

## Example

``` r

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

rgeoproc replaces the R_raster script collection. The legacy names
(`fRasterClip()`, `fVectorZonalStats()`, `nctime_get()` and the rest)
were deprecated in 0.1.0 and removed in 0.2.0.
[PORTING.md](https://artessen.github.io/rgeoproc/PORTING.md) maps each
one to its replacement and lists the behaviour changes and bugs fixed in
the port; [ROADMAP.md](https://artessen.github.io/rgeoproc/ROADMAP.md)
records how the later additions were assessed.

## Development and local copies

GitHub (`main` on <https://github.com/artessen/rgeoproc>) is the single
source of truth. Work happens in one development clone, where code is
edited, tested (`devtools::test()`, `R CMD check`) and committed, then
pushed. Any other local copy, such as a backup mirror on an archive
disk, is a read-only clone that is only ever updated with
`git pull --ff-only` right after a push, and is never edited or pushed
from. A refused fast-forward means a mirror was edited by mistake and
must be inspected before anything is discarded. Machine-specific paths
and commands are kept in an untracked local note, not in this
repository.

## Citation

> Hrast Essenfelder, A. (2026). *rgeoproc: Geoprocessing Utilities for
> Large Raster, Vector and NetCDF Files* (Version v0.2.2) \[Computer
> software\]. Zenodo. <https://doi.org/10.5281/zenodo.25186238>

``` bibtex
@software{HrastEssenfelder2026rgeoproc,
  author    = {Hrast Essenfelder, Arthur},
  title     = {{rgeoproc}: Geoprocessing Utilities for Large Raster, Vector and {NetCDF} Files},
  version   = {v0.2.2},
  year      = {2026},
  publisher = {Zenodo},
  doi       = {10.5281/zenodo.25186238},
  url       = {https://github.com/artessen/rgeoproc}
}
```

Each release has its own DOI on Zenodo: cite the one of the release you
used. The concept DOI <https://doi.org/10.5281/zenodo.25186237> always
resolves to the latest release.

## Acknowledgements

The development of `rgeoproc` was assisted by Claude (Anthropic), see
[`ACKNOWLEDGEMENTS.md`](https://artessen.github.io/rgeoproc/ACKNOWLEDGEMENTS.md).

## Licence

MIT, see [LICENSE.md](https://artessen.github.io/rgeoproc/LICENSE.md).
