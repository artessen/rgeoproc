# Aggregate NetCDF files over time to rasters

For each NetCDF file, summarises a variable over the time steps between
`start` and `end` (e.g. the maximum or the 99th percentile), writing a
GeoTIFF and optionally a point layer of cell centres.

## Usage

``` r
nc_aggregate_time(
  files,
  fun = "mean",
  probs = NULL,
  var = NULL,
  start = NULL,
  end = NULL,
  time_name = "time",
  out_dir = NULL,
  save_raster = TRUE,
  save_points = FALSE,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- files:

  Character vector of NetCDF paths.

- fun:

  Aggregation: `"mean"`, `"sum"`, `"min"`, `"max"`, `"median"`, `"sd"`
  or `"quantile"`.

- probs:

  Probabilities for `fun = "quantile"`, e.g. `0.99`.

- var:

  Variable name. Defaults to the first variable of each file.

- start, end:

  Optional first and last date or date-time in ISO format (e.g.
  `"1991-02-01"`), inclusive, compared in the calendar of the file.

- time_name:

  Name of the time dimension.

- out_dir:

  Output directory. Defaults to each file's directory.

- save_raster:

  Logical. Write `<file>_<fun><probs>.tif`?

- save_points:

  Logical. Also write the cell centres with their values as
  `<file>_<fun><probs>.gpkg`?

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The written paths, invisibly.

## Details

Unlike the legacy `fNetCDFtoRasterAggregate()`, missing values are
ignored (`na.rm = TRUE`) instead of being replaced by zero.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)

## Examples

``` r
if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
  nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
  out <- nc_aggregate_time(nc, fun = "max", start = "2001-01-01", out_dir = tempdir(),
                           overwrite = TRUE)
  terra::rast(out)
}
#> class       : SpatRaster
#> size        : 8, 10, 1  (nrow, ncol, nlyr)
#> resolution  : 0.5, 0.5  (x, y)
#> extent      : 10, 15, 44, 48  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source      : pr_monthly_max.tif
#> name        :       max
#> min value   : 84.300003
#> max value   :     255.5
```
