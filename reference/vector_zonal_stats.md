# Zonal statistics of a raster over polygons

Summarises the raster cells covered by each polygon with
[`exactextractr::exact_extract()`](https://isciences.gitlab.io/exactextractr/reference/exact_extract.html),
weighting partially covered cells by their covered fraction, and writes
the polygons with the result attached.

## Usage

``` r
vector_zonal_stats(
  polygons,
  input,
  output = NULL,
  fun = "mean",
  field = "Z",
  weights = NULL,
  quantiles = NULL,
  layer = NULL,
  ncores = 1,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- polygons:

  Polygon layer (path or `sf`).

- input:

  Path to the raster to summarise.

- output:

  Output vector path. Defaults to `<polygons>_zstats.<ext>`.

- fun:

  Summary operation of `exact_extract()`: `"min"`, `"max"`, `"count"`,
  `"sum"`, `"mean"` (default), `"median"`, `"quantile"`, `"mode"`,
  `"majority"`, `"minority"`, `"variety"`, `"variance"`, `"stdev"`,
  `"coefficient_of_variation"`, `"weighted_mean"`, `"weighted_sum"`,
  among others.

- field:

  Name of the result attribute (default `"Z"`). Ignored when `fun`
  returns several columns (e.g. several quantiles).

- weights:

  Weighting raster (path or `SpatRaster`) for `"weighted_mean"` and
  `"weighted_sum"`.

- quantiles:

  Quantiles for `fun = "quantile"`.

- layer:

  Layer name for `polygons`, if needed.

- ncores:

  Number of parallel processes (forked; 1 on Windows).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The polygons with the statistics attached (`sf`), invisibly. Also
written to `output`.

## See also

Other vector:
[`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md),
[`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md),
[`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md),
[`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md),
[`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md)

## Examples

``` r
if (requireNamespace("exactextractr", quietly = TRUE)) {
  districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
  dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
  z <- vector_zonal_stats(districts, dem, tempfile(fileext = ".gpkg"), fun = "mean",
                          field = "mean_elev")
  sf::st_drop_geometry(z)
}
#>   name population mean_elev
#> 1 West       1200  124.0474
#> 2 East        800  124.4000
```
