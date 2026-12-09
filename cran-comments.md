## Submission

This is a new submission.

## Test environments

* Local: Ubuntu 26.04, R 4.5.2, GDAL 3.12.2, GRASS GIS 8.4.2, CDO.
* GitHub Actions: ubuntu-latest (R devel, release, oldrel-1), macos-latest (release), windows-latest (release).
* win-builder: R-devel (2026-12-09 r91045 ucrt).

## R CMD check results

0 errors | 0 warnings | 1 note

* New submission.
* Possibly misspelled words in DESCRIPTION (Geoprocessing, geoprocessing, geospatial, rasterise, reproject): these are standard GIS terms, spelled correctly (British spelling for 'rasterise').

## Notes for the reviewers

* Functions that wrap the external tools GRASS GIS (`raster_watershed()`, `raster_from_contours()`, `raster_depressions()`, `hazard_pluvial_flood()`) and CDO (`nc_zonal_stats_cdo()`) check for the tool at run time and stop with an informative error when it is missing. Their examples are wrapped in `\dontrun{}` and their tests are skipped on CRAN, because CRAN machines do not provide these tools.
* `raster_from_wms()` needs network access; its example is in `\dontrun{}` and its live test only runs when the environment variable `RGEOPROC_NETWORK_TESTS` is `"true"`.
* Examples, tests and the vignette write only to `tempdir()`. Tests and the vignette limit GDAL to two threads with `options(rgeoproc.threads = 2)`.
