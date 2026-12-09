# Return levels from block maxima, fitted per cell (GEV)

Fits a stationary generalised extreme value (GEV) distribution to the
block maxima of every cell of a multi-layer raster (one layer per block,
typically one per year, e.g. from
[`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md))
and writes one return-level raster per return period, plus a diagnostics
raster. Processing is block-wise with
[`terra::app()`](https://rspatial.github.io/terra/reference/app.html),
so global grids need no tiling.

## Usage

``` r
raster_return_levels(
  input,
  return_periods,
  out_dir,
  prefix = NULL,
  method = c("lmoments", "mle"),
  min_years = 20,
  bounds = NULL,
  ncores = 1,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Multi-layer raster (path or `SpatRaster`), one layer per block
  maximum.

- return_periods:

  Numeric vector of return periods (in blocks), e.g. `c(10, 50, 100)`.

- out_dir:

  Output directory.

- prefix:

  File name prefix. Defaults to the input file name.

- method:

  `"lmoments"` (default; L-moments with 'lmom', fast and robust for
  short records) or `"mle"` (maximum likelihood with 'extRemes',
  slower).

- min_years:

  Minimum number of valid maxima for a fit (default 20).

- bounds:

  Optional length-2 vector `c(lower, upper)` clamping return levels for
  variables with physical bounds (e.g. 0 to 100 for an index in
  percent). Clamped cells are flagged in the diagnostics.

- ncores:

  Number of cores used by
  [`terra::app()`](https://rspatial.github.io/terra/reference/app.html).

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

Invisibly, a named character vector of the written paths: `RP<T>` for
each return period and `diagnostics` for `<prefix>_gev_diagnostics.tif`.
Its layers are `location`, `scale`, `shape` (\\\xi\\; positive means a
heavy, unbounded upper tail, negative a bounded one), `n` (valid
maxima), `status` (0 fitted, 1 too few maxima, 2 constant series, 3 fit
failed) and `clamped` (1 if any return level was clamped to `bounds`).

## Details

The return level \\z_T\\ for return period \\T\\ (in units of the block,
i.e. years for annual maxima) is the GEV quantile at non-exceedance
probability \\1 - 1/T\\.

**Assumptions to report with the results.** The fit is stationary and
assumes independent, identically distributed maxima. Return levels far
beyond the record length are extrapolations governed mainly by the shape
parameter, the least well estimated one: treat periods beyond about
twice the record as indicative, and report the record length, the block,
the method and the shape parameter alongside any return level.

## References

Hosking, J. R. M.: L-moments: analysis and estimation of distributions
using linear combinations of order statistics, J. R. Stat. Soc. B, 52,
105-124, 1990.

## See also

Other extremes:
[`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md)

## Examples

``` r
if (requireNamespace("lmom", quietly = TRUE)) {
  am <- system.file("extdata", "wind_annual_max.tif", package = "rgeoproc")
  rl <- raster_return_levels(am, c(10, 100), out_dir = tempfile(), prefix = "wind")
  terra::rast(rl[["RP100"]])
  terra::rast(rl[["diagnostics"]])[["shape"]]
}
#> class       : SpatRaster
#> size        : 10, 10, 1  (nrow, ncol, nlyr)
#> resolution  : 500, 500  (x, y)
#> extent      : 4000000, 4005000, 3000000, 3005000  (xmin, xmax, ymin, ymax)
#> coord. ref. : ETRS89-extended / LAEA Europe (EPSG:3035)
#> source      : wind_gev_diagnostics.tif
#> name        :     shape
#> min value   : -0.375661
#> max value   :  0.479941
```
