# Reproject a raster

Warps a raster to a new CRS with `gdalwarp`.

## Usage

``` r
raster_reproject(
  input,
  crs,
  output = NULL,
  method = "near",
  normalised_sum = FALSE,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- crs:

  Target CRS, e.g. `"EPSG:3857"`.

- output:

  Output path. Defaults to `<input>_<crs>.tif`.

- method:

  Resampling method, one of `"near"`, `"bilinear"`, `"cubic"`,
  `"cubicspline"`, `"lanczos"`, `"average"`, `"rms"`, `"mode"`, `"max"`,
  `"min"`, `"med"`, `"q1"`, `"q3"`, `"sum"`.

- normalised_sum:

  Logical. Rescale the output so that the sum of its cells equals the
  sum of the input cells (for count-like quantities such as population).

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
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
raster_reproject(dem, "EPSG:4326", out, method = "bilinear")
terra::rast(out)
#> class       : SpatRaster
#> size        : 31, 58, 1  (nrow, ncol, nlyr)
#> resolution  : 0.001252668, 0.001252668  (x, y)
#> extent      : 5.514427, 5.587081, 50.0239, 50.06273  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source      : file211c4484d15c.tif
#> name        : elevation
```
