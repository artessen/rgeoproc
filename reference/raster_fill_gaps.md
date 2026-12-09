# Fill NoData gaps by neighbourhood interpolation

Fills NoData cells from valid cells within a circular window, growing
the filled area in steps of `step` cells until `distance` cells are
reached. Valid cells are never modified. This is a terra
re-implementation of the GRASS `r.fill.stats` approach used by the
legacy `fRasterFillNulls()`, so GRASS is no longer needed; values can
differ slightly from `r.fill.stats`.

## Usage

``` r
raster_fill_gaps(
  input,
  output = NULL,
  method = "wmean",
  distance = 3,
  step = 3,
  polygons = NULL,
  layer = NULL,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- output:

  Output GeoTIFF path. Defaults to `<input>_filled.tif`.

- method:

  `"wmean"` (inverse-distance-squared weighted mean, default; `"idw"` is
  a synonym), `"mean"`, `"median"` or `"mode"` (the last two suit
  categorical data).

- distance:

  Maximum fill distance, in cells.

- step:

  Window radius, in cells, of each fill iteration.

- polygons:

  Optional polygon layer (path or `sf`): only gaps inside are filled.

- layer:

  Layer name for `polygons`, if needed.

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
out <- tempfile(fileext = ".tif")
raster_fill_gaps(dem, out, method = "wmean", distance = 2, step = 1)
c(before = sum(is.na(terra::values(terra::rast(dem)))),
  after = sum(is.na(terra::values(terra::rast(out)))))
#> before  after 
#>      4      0 
```
