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
