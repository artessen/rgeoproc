# Fill missing attribute values from neighbouring polygons

Iteratively replaces `NA` values of `field` with a summary (`fun`) of
the values of the polygons that touch or overlap it. Polygons with the
fewest missing neighbours are filled first, and filled values are used
in later iterations. Polygons with no valued neighbour at all (e.g.
islands) stay `NA` and trigger a warning.

## Usage

``` r
vector_fill_missing(
  input,
  field,
  output = NULL,
  fun = "mean",
  layer = NULL,
  check_autocorrelation = FALSE,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Polygon layer (path or `sf`).

- field:

  Name of the attribute to fill.

- output:

  Output vector path. Defaults to `<input>_filled.<ext>`.

- fun:

  Name of a summary function accepting `na.rm`, e.g. `"mean"` (default),
  `"median"`, `"min"`, `"max"`.

- layer:

  Layer name, if needed.

- check_autocorrelation:

  Logical. Print Moran's I of `field` (inverse squared distance between
  centroids, requires 'ape') before filling, to check that neighbours
  are informative?

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The filled layer (`sf`), invisibly. Also written to `output`.

## See also

Other vector:
[`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md),
[`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md),
[`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md),
[`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md),
[`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)

## Examples

``` r
g <- sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 3, ymax = 3))), n = 3)
p <- sf::st_sf(v = c(1, 2, 3, 4, NA, 6, 7, 8, 9), geometry = g)
filled <- vector_fill_missing(p, "v", tempfile(fileext = ".gpkg"))
#> writing: substituting ENGCRS["Undefined Cartesian SRS with unknown unit"] for missing CRS
filled$v
#> [1] 1 2 3 4 5 6 7 8 9
```
