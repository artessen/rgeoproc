# Repair invalid geometries

Reports invalid geometries and repairs them with
[`sf::st_make_valid()`](https://r-spatial.github.io/sf/reference/valid.html).
Replaces the legacy `cleangeo`- and GRASS-based `fVectorFixGeometry()`.

## Usage

``` r
vector_fix_geometry(
  input,
  output = NULL,
  layer = NULL,
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Vector layer path.

- output:

  Output path. Defaults to `<input>_clean.<ext>`.

- layer:

  Layer name, if needed.

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The output path, invisibly (`NULL` if nothing needed fixing and nothing
was written).

## See also

Other vector:
[`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md),
[`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md),
[`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md),
[`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md),
[`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)

## Examples

``` r
bow <- sf::st_sf(id = 1, geometry = sf::st_sfc(sf::st_polygon(list(rbind(
  c(0, 0), c(1, 1), c(1, 0), c(0, 1), c(0, 0)))), crs = 3035))
f <- tempfile(fileext = ".gpkg")
sf::st_write(bow, f, quiet = TRUE)
out <- vector_fix_geometry(f, tempfile(fileext = ".gpkg"))
#> /tmp/RtmpDDWkIR/file214132e5746e.gpkg: 1 invalid geometry:
#>   1 x Self-intersection
sf::st_is_valid(sf::st_read(out, quiet = TRUE))
#> [1] TRUE
```
