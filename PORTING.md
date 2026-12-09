# Porting notes: R_raster to rgeoproc 0.1.0

This file records how the R_raster scripts were ported: the name
mapping, dependency changes, intentional behaviour changes, bugs found
and fixed, and the references checked.

## Name mapping

The legacy names were kept as deprecated wrappers in 0.1.0 and removed
in 0.2.0. Arguments were renamed to snake_case (see each function’s
help).

| Legacy R_raster function              | rgeoproc function         |
|---------------------------------------|---------------------------|
| `fRasterAssignProjection`             | raster_assign_crs()       |
| `fRasterCalculator`                   | raster_calc()             |
| `fRasterClip`                         | raster_clip()             |
| `fRasterCompatible`                   | raster_align()            |
| `fRasterCompress`                     | raster_compress()         |
| `fRasterDEMtoWatershed`               | raster_watershed()        |
| `fRasterExtractCentroids`             | raster_centroids()        |
| `fRasterExtractGrid`                  | raster_grid()             |
| `fRasterFillNulls`                    | raster_fill_gaps()        |
| `fRasterFromContourLines`             | raster_from_contours()    |
| `fRasterFromIrregularPoints`          | interp_points_to_raster() |
| `fRasterMask`                         | raster_mask_binary()      |
| `fRasterMosaic`                       | raster_mosaic()           |
| `fRasterNullFromValue`                | raster_value_to_nodata()  |
| `fRasterNullToValue`                  | raster_nodata_to_value()  |
| `fRasterOverlay`                      | raster_overlay()          |
| `fRasterReclassify`                   | raster_reclassify()       |
| `fRasterReproject`                    | raster_reproject()        |
| `fRasterScaleResample`                | raster_rescale()          |
| `fRasterTiles`                        | raster_tiles()            |
| `fRasterToIrregularPoints`            | interp_raster_to_points() |
| `fRasterToXYZ`                        | raster_to_xyz()           |
| `fRasterize`, `fFasterize`            | raster_rasterize()        |
| `fPolygonize`                         | raster_polygonize()       |
| `fVectorZonalStats`                   | vector_zonal_stats()      |
| `fVectorFixGeometry`                  | vector_fix_geometry()     |
| `fVectorFillInMissingData`            | vector_fill_missing()     |
| `fVectorCreateRingAroundPolygon`      | vector_ring()             |
| `fVectorReproject`                    | vector_reproject()        |
| `fNetCDFClip`                         | nc_clip()                 |
| `nctime_get`                          | nc_time()                 |
| `fNetCDF_ZonalStats`                  | nc_zonal_stats()          |
| `fNetCDF_ZonalStatsCDO`               | nc_zonal_stats_cdo()      |
| `fNetCDFtoRasterAggregate`            | nc_aggregate_time()       |
| `fNetCDFfromStationToLonlat`          | nc_stations_to_grid()     |
| `fGridDataToNetCDF`                   | griddata_to_nc()          |
| `fCombineDepthVelocity`               | hazard_depth_velocity()   |
| `fGreenAmptParametersFromSoilTexture` | soil_green_ampt()         |

## Dependencies replaced

The scripts depended on packages that have been archived on CRAN and no
longer install on current R: `gdalUtils`, `rgdal`, `rgeos`, `rgrass7`
and `cleangeo`. They also used `raster` and `sp`, now superseded. In
rgeoproc, GDAL utilities run through
[`sf::gdal_utils()`](https://r-spatial.github.io/sf/reference/gdal_utils.html)
(no GDAL command-line tools or Python needed), raster algebra uses
`terra`, vector work uses `sf`, and GRASS is called through `rgrass`. CF
time decoding uses `CFtime` instead of `PCICt`, which has been archived
on CRAN. `fasterize`, `ncmeta`, `zoo`, `doParallel` and `foreach` were
dropped.
[`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md)
and
[`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md)
no longer need GRASS at all.

## Conventions applied to every function

- snake_case names grouped by family (`raster_`, `vector_`, `nc_`,
  `interp_`), and snake_case arguments: `input`, `output`, `ref`,
  `polygons`, `layer`, `overwrite`, `verbose`, `gdal_options`, `ncores`.
- No [`library()`](https://rdrr.io/r/base/library.html),
  [`source()`](https://rdrr.io/r/base/source.html) or
  [`setwd()`](https://rdrr.io/r/base/getwd.html) calls inside functions,
  and no temporary files in the working directory: temporary files go to
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) and are removed on
  exit.
- Outputs are never overwritten unless `overwrite = TRUE`.
- Output paths are built with
  [`tools::file_path_sans_ext()`](https://rdrr.io/r/tools/fileutils.html)
  rather than `sub(".tif", ...)`, whose unescaped dot matched any
  character.
- Every function returns its output path (or result table) invisibly.

## Behaviour changes

| Function | Change |
|----|----|
| `raster_align` (was `fRasterCompatible`) | No longer overwrites the input when `output` is missing (default `<input>_aligned.tif`). When the input already matches `ref`, it is copied to `output` instead of writing nothing. |
| `raster_clip` | The clip window is snapped outwards to whole input cells and no `-tap` is used, so the output is exactly on the input grid (the legacy `-tap` could shift grids not aligned to multiples of the resolution). The `tiles` option was removed: GDAL warping is already multi-threaded. |
| `raster_rasterize` | Merges `fRasterize` (GDAL) and `fFasterize` (fasterize) into one [`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html) call with the same cell-centre rule. |
| `raster_fill_gaps` (was `fRasterFillNulls`) | Re-implemented with [`terra::focal()`](https://rspatial.github.io/terra/reference/focal.html) (inverse-distance-squared weights, circular window) instead of GRASS `r.fill.stats`. Same algorithm and defaults, values can differ slightly. |
| `raster_overlay` | Uses `terra::merge(first = TRUE)` instead of GRASS `r.patch`. Inputs on a different grid now raise an error unless `align = TRUE`. |
| `raster_polygonize`, `raster_mask_binary` | Vector output defaults to GeoPackage. |
| `raster_watershed` | Outputs GeoPackages named `<dem>_catchments.gpkg`, `<dem>_streams.gpkg`, `<dem>_catchment_<i>.gpkg`, `<dem>_streams_<i>.gpkg` (was Shapefiles). |
| `raster_from_contours` | New `res` argument: the legacy function relied on whatever resolution the GRASS region happened to have. With `ref`, the GRASS region is set to the reference grid directly. |
| `vector_fix_geometry` | Uses [`sf::st_make_valid()`](https://r-spatial.github.io/sf/reference/valid.html) instead of `cleangeo` and GRASS `v.clean.ogr`. |
| `vector_reproject` | Output format follows the output extension (the legacy function wrote GeoPackage content into a `.shp` name). |
| `nc_aggregate_time` (was `fNetCDFtoRasterAggregate`) | Missing values are ignored (`na.rm = TRUE`) instead of being set to zero, which biased means and minima. Reads the grid with `terra` instead of rebuilding it from points, and keeps the file’s CRS (the legacy version forced WGS84). |
| `nc_zonal_stats` | Column names are the decoded time stamps; the legacy [`zoo::as.yearmon()`](https://rdrr.io/pkg/zoo/man/yearmon.html) names assumed monthly data and produced duplicate names for daily data. |
| `nc_time` (was `nctime_get`) | Returns a character vector (the legacy alias still returns a one-column matrix). Fails on `months since` or `years since` units instead of silently returning the origin date. New `time_name` argument. |
| `nc_stations_to_grid` | Coordinates are written at cell centres. The legacy version wrote `seq(xmin, xmax, length.out = n)`, i.e. cell edges with a spacing of extent/(n-1), shifting the grid. |
| `griddata_to_nc` | CF-compliant units (`degrees_east`, `degrees_north`) and `standard_name = "time"`. The variable description goes to `long_name` rather than to `standard_name`, which CF reserves for names from its standard table. |
| `hazard_depth_velocity` | Vectorised, and accepts rasters. Identical classes to the scalar legacy function (checked in the tests on a dense depth-velocity grid). |
| `soil_green_ampt` | The silt class takes the silt loam parameters instead of the sand ones (see References checked). Stops with a message when the inputs look like fractions (0 to 1). The legacy header said 0 to 1 but the code rounds to integers and forces the sum to 100, so it only worked with percentages. |

## Bugs found in the legacy scripts

- `fRasterReproject`: the `method` argument was ignored
  (`r = "bilinear"` was hard-coded).
- `fRasterCalculator`: called `fRasterNullToValue()` with four arguments
  where it accepts three, so `updateNoData = TRUE` failed.
- `fRasterFromContourLines`: referenced an undefined `rasterClip` during
  clean-up, and called
  `fRasterCompatible(rasterReference, rasterOutput)` with the arguments
  swapped, which would have overwritten the reference raster.
- `fRasterMask`: `--calc="A/A"` divides by zero on cells with value 0,
  so valid zero cells were lost.
- `fRasterFillNulls`: the method list contained the typo `"meadian"`, so
  `method = "median"` printed an error message (but then ran).
- `fRasterReclassify`: hard-coded, user-specific temporary directory,
  deleted recursively at the end.
- `fRasterMosaic`, `fRasterNullFromValue`: wrote `GDAL_tmp.vrt` into the
  working directory, so two parallel calls collided.
- `fRasterTiles`, `fRasterClip(tiles = TRUE)`: listed every `*_tile.tif`
  in the working directory, picking up tiles from other rasters.
- `fVectorFillInMissingData`: looped forever when a polygon had no
  valued neighbour (e.g. an island), and the Shapefile branch passed
  `write_sf()` arguments in the wrong order.
- `fVectorZonalStats`: multi-column results (e.g. several quantiles)
  were flattened into one vector; the `vWeights` documentation described
  a vector where `exact_extract()` expects a raster.
- `fNetCDFClip`: failed when `feature` was not given (`sFile[feature, ]`
  on a missing argument).
- `fRasterOverlay`: compared a 4-element extent with `!=` inside `if()`,
  which errors on R \>= 4.2.

## References checked

Both open questions from the port were checked against the literature on
2026-12-09.

- [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
  parameter table. The R_raster header gave conductivity in mm/s and
  called `psi` “soil porosity”; both labels were wrong. The values are
  the texture-class means of Rawls, Brakensiek and Miller (1983, J.
  Hydraul. Eng., <doi:10.1061/(ASCE)0733-9429(1983)109:1(62)>, existence
  verified with scite). The primary text was not accessible, so units
  were confirmed from secondary sources that reproduce the table: Tügel
  et al. (2021, Environ. Model. Assess.,
  <doi:10.1007/s10666-021-09788-0>) quote sand 11.78 cm/h and sandy loam
  1.09 cm/h after Rawls et al. and label the columns effective porosity
  (m3/m3), K (cm/h) and suction head (cm); a WVU thesis
  (<doi:10.33915/etd.1152>) gives K in cm/hr and suction head in cm for
  the same table. A local course-notes table credited to Maidment (1993)
  lists the same suction heads but saturated conductivities about twice
  as large (sand 23.56, loamy sand 5.98, sandy loam 2.18 cm/h), and
  total rather than effective porosity (sand 0.437 against 0.417). So
  `Kappa` is the Green-Ampt wetted-zone conductivity of Rawls et
  al. (1983), in cm/h, not the saturated conductivity, and `Theta` is
  effective porosity. The documentation now says so. The silt class
  takes the silt loam values (0.65 cm/h, 16.68 cm, 0.486), which match
  the silt loam suction head of the Maidment table.
- [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md)
  reference. The paper is McLuckie, Babister, Smith and Thomson (2014),
  “Updating national guidance on best practice flood risk management”,
  Floodplain Management Association National Conference, Deniliquin, May
  2014 (PDF on the AIDR knowledge hub). The venue is inferred from the
  paper itself, which refers to a companion paper “to this conference”
  listed as Floodplain Management Association Conference, Deniliquin,
  May 2014. Its Figure 7 (“Combined Flood Hazard Curves”) credits the
  curves to Smith, Davey and Cox (2014), Flood Hazard, UNSW Water
  Research Laboratory Technical Report 2014/07. Every boundary in the
  code was compared with Figure 7 and matches: H1/H2 at d = 0.3 m or dv
  = 0.3 m2/s; H2/H3 at d = 0.5 m; H3/H4 at d = 1.2 m or dv = 0.6 m2/s, a
  curve that continues below 0.5 m depth; H4/H5 at d = 2 m, v = 2 m/s or
  dv = 1 m2/s; H5/H6 at d = 4 m, v = 4 m/s or dv = 4 m2/s. Both
  references are now in the documentation.
