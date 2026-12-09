# Overlay rasters, filling gaps in order of priority

Combines several rasters into one: each cell takes the value of the
first raster in `inputs` that has data there, so earlier rasters overlay
later ones (as GRASS `r.patch`). The output covers the union of the
input extents on the grid of the first raster.

## Usage

``` r
raster_overlay(
  inputs,
  output,
  align = FALSE,
  method = "bilinear",
  gdal_options = gdal_co(),
  overwrite = FALSE
)
```

## Arguments

- inputs:

  Character vector of raster paths, highest priority first.

- output:

  Output GeoTIFF path.

- align:

  Logical. Resample rasters that are not on the grid of the first one?
  If `FALSE` (default) such inputs raise an error.

- method:

  Resampling method used when `align = TRUE`.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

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
[`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md),
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
top <- tempfile(fileext = ".tif")
raster_value_to_nodata(dem, top, value = 0)
filled <- tempfile(fileext = ".tif")
raster_nodata_to_value(dem, filled, value = 0)
out <- tempfile(fileext = ".tif")
raster_overlay(c(top, filled), out)
sum(is.na(terra::values(terra::rast(out))))
#> [1] 0
```
