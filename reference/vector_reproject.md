# Reproject a vector layer

Transforms a vector file to a new CRS with GDAL `ogr2ogr`, streaming
features rather than loading them. The output format follows the output
extension.

## Usage

``` r
vector_reproject(input, crs, output = NULL, overwrite = FALSE, verbose = FALSE)
```

## Arguments

- input:

  Vector layer path.

- crs:

  Target CRS, e.g. `"EPSG:3035"`.

- output:

  Output path. Defaults to `<input>_reprojected.<ext>`.

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The output path, invisibly.

## See also

Other vector:
[`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md),
[`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md),
[`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md),
[`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md),
[`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)

## Examples

``` r
districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
out <- vector_reproject(districts, "EPSG:4326", tempfile(fileext = ".gpkg"))
sf::st_crs(sf::st_read(out, quiet = TRUE))$epsg
#> [1] 4326
```
