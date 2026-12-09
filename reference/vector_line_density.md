# Line length or density per raster cell

Rasterises a line layer (e.g. roads, rivers, power lines) as the total
line length within each cell, or as a density per km\\^2\\. The grid is
taken from `ref`, or built over the lines with resolution `res`.

## Usage

``` r
vector_line_density(
  lines,
  output,
  ref = NULL,
  res = NULL,
  density = FALSE,
  unit = c("m", "km"),
  layer = NULL,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- lines:

  Line layer (path or `sf`).

- output:

  Output GeoTIFF path.

- ref:

  Optional reference raster defining the grid; lines are reprojected to
  its CRS.

- res:

  Cell size, in CRS units, when `ref` is `NULL`. The layer must then be
  in a projected CRS.

- density:

  Logical. Return length per km\\^2\\ (in `unit` per km\\^2\\) instead
  of length per cell?

- unit:

  Length unit: `"m"` (default) or `"km"`.

- layer:

  Layer name for `lines`, if needed.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## See also

Other vector:
[`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md),
[`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md),
[`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md),
[`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md),
[`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)

## Examples

``` r
roads <- system.file("extdata", "roads.gpkg", package = "rgeoproc")
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
vector_line_density(roads, out, ref = dem, density = TRUE, unit = "km")
terra::global(terra::rast(out), "max", na.rm = TRUE)
#>                        max
#> length_km_per_km2 20.01601
```
