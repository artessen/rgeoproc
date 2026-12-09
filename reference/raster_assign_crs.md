# Assign a CRS to a raster without reprojecting it

Overwrites the CRS metadata of a raster in place. Cell values and the
grid are untouched: use this to fix a missing or wrong CRS, and
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md)
to transform the data.

## Usage

``` r
raster_assign_crs(input, crs, verbose = FALSE)
```

## Arguments

- input:

  Path to the raster to edit (modified in place).

- crs:

  Target CRS, any form GDAL accepts (e.g. `"EPSG:3857"`).

- verbose:

  Logical. Print progress?

## Value

The input path, invisibly.

## Details

If the GDAL command-line tool `gdal_edit.py` (or `gdal_edit`) is
available the header is edited in place, otherwise the file is
rewritten.

## See also

Other raster:
[`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md),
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
f <- tempfile(fileext = ".tif")
file.copy(dem, f)
#> [1] TRUE
raster_assign_crs(f, "EPSG:3035")
terra::crs(terra::rast(f), describe = TRUE)$code
#> [1] "3035"
```
