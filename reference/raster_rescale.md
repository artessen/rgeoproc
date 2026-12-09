# Resample a raster by a scale factor

Multiplies the cell size of a raster by `scale` (e.g. `scale = 2`
doubles the cell size, halving the number of rows and columns) while
keeping its extent and CRS.

## Usage

``` r
raster_rescale(
  input,
  scale,
  output = NULL,
  method = "bilinear",
  normalised_sum = FALSE,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- scale:

  Positive numeric scale factor applied to the cell size. A length-2
  vector scales x and y separately.

- output:

  Output path. Defaults to `<input>_x<scale>.tif`.

- method:

  Resampling method (default `"bilinear"`). Use `"average"`, `"mode"` or
  `"sum"` when aggregating to coarser cells.

- normalised_sum:

  Logical. Rescale the output so that the sum of its cells equals the
  sum of the input cells (for count-like quantities).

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
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
raster_rescale(dem, 2, out, method = "average")
dim(terra::rast(out))
#> [1] 20 25  1
```
