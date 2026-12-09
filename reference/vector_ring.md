# Create rings (outer buffers) around polygons

For each polygon, returns the band between its boundary and its buffer
at distance `width`, i.e. `buffer(polygon, width) - polygon`. Attributes
are kept.

## Usage

``` r
vector_ring(
  input,
  width,
  output = NULL,
  layer = NULL,
  ncores = 1,
  overwrite = FALSE
)
```

## Arguments

- input:

  Polygon layer (path or `sf`).

- width:

  Ring width, in the units of the layer CRS.

- output:

  Output vector path. Defaults to `<input>_ring.<ext>`.

- layer:

  Layer name, if needed.

- ncores:

  Number of parallel processes (forked; 1 on Windows).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## See also

Other vector:
[`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md),
[`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md),
[`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md),
[`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md),
[`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)

## Examples

``` r
districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
out <- vector_ring(districts, width = 200, tempfile(fileext = ".gpkg"))
sf::st_area(sf::st_read(out, quiet = TRUE))
#> Units: [m^2]
#> [1] 2365606 2365606
```
