# Rasterise a vector layer on the grid of a reference raster

Burns a constant or an attribute of a vector layer into a new raster
with the CRS, extent and resolution of `ref`. Cells not covered keep
NoData. Replaces both `fRasterize()` and `fFasterize()`.

## Usage

``` r
raster_rasterize(
  polygons,
  ref,
  output,
  burn = 1,
  layer = NULL,
  touches = FALSE,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- polygons:

  Vector layer (path or `sf`); points and lines also work.

- ref:

  Path to the reference raster defining the output grid.

- output:

  Output GeoTIFF path.

- burn:

  A number burnt into every covered cell, or the name of a numeric
  attribute of `polygons`.

- layer:

  Layer name for `polygons`, if needed.

- touches:

  Logical. Burn every cell touched by a polygon (`TRUE`) or only cells
  whose centre is inside (`FALSE`, default)?

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The output path, invisibly.

## See also

Other raster:
[`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md),
[`raster_assign_crs()`](https://artessen.github.io/rgeoproc/reference/raster_assign_crs.md),
[`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md),
[`raster_centroids()`](https://artessen.github.io/rgeoproc/reference/raster_centroids.md),
[`raster_clip()`](https://artessen.github.io/rgeoproc/reference/raster_clip.md),
[`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md),
[`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md),
[`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md),
[`raster_grid()`](https://artessen.github.io/rgeoproc/reference/raster_grid.md),
[`raster_mask_binary()`](https://artessen.github.io/rgeoproc/reference/raster_mask_binary.md),
[`raster_mosaic()`](https://artessen.github.io/rgeoproc/reference/raster_mosaic.md),
[`raster_nodata_to_value()`](https://artessen.github.io/rgeoproc/reference/raster_nodata_to_value.md),
[`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md),
[`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
raster_rasterize(districts, dem, out, burn = "population")
terra::freq(terra::rast(out))
#>   layer value count
#> 1     1   800   748
#> 2     1  1200   748
```
