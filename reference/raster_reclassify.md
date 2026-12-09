# Reclassify raster values

Maps ranges or single values to new values with
[`terra::classify()`](https://rspatial.github.io/terra/reference/classify.html).

## Usage

``` r
raster_reclassify(
  input,
  output,
  rcl,
  include_lowest = FALSE,
  right = TRUE,
  datatype = "FLT4S",
  gdal_options = gdal_co(),
  overwrite = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- output:

  Output GeoTIFF path.

- rcl:

  Reclassification table: a matrix or the path to a header-less CSV
  file. Three columns mean `from, to, becomes` (ranges); two columns
  mean `is, becomes` (exact values, useful for integer classes).

- include_lowest:

  Logical. Include the lowest `from` value in the first interval (or the
  highest `to` value when `right = FALSE`)?

- right:

  Logical. Intervals closed on the right (and open on the left)? `NA`
  leaves both ends open.

- datatype:

  Output data type (default `"FLT4S"`).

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
[`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md),
[`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md),
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
rcl <- cbind(c(0, 105, 115), c(105, 115, 200), c(1, 2, 3))
raster_reclassify(dem, out, rcl, datatype = "INT1U")
terra::freq(terra::rast(out))
#>   layer value count
#> 1     1     1    62
#> 2     1     2   438
#> 3     1     3  1496
```
