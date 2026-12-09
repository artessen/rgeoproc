# Block maxima (or minima, sums, means) of NetCDF time series

Aggregates a gridded NetCDF time series into one layer per block
(calendar year or month), e.g. the annual maxima used by
[`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md).
Blocks are taken from the decoded CF time axis
([`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md)),
so non-standard calendars are honoured. Several files covering
consecutive periods of the same variable can be given at once.

## Usage

``` r
nc_block_maxima(
  files,
  output,
  block = c("year", "month"),
  fun = c("max", "min", "sum", "mean"),
  var = NULL,
  time_name = "time",
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- files:

  Character vector of NetCDF paths on the same grid.

- output:

  Output GeoTIFF path (one layer per block, named after it).

- block:

  `"year"` (default) or `"month"`.

- fun:

  `"max"` (default), `"min"`, `"sum"` or `"mean"`.

- var:

  Variable name. Defaults to the first variable.

- time_name:

  Name of the time dimension.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## Details

Incomplete blocks (e.g. a partial first or last year) are kept as they
are: drop them before fitting extremes, since a maximum over a partial
block is biased low.

## See also

Other extremes:
[`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md)

## Examples

``` r
if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
  nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
  out <- nc_block_maxima(nc, tempfile(fileext = ".tif"))
  names(terra::rast(out))
}
#> [1] "2000" "2001"
```
