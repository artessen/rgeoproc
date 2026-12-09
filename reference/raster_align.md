# Align a raster to the grid of a reference raster

Reprojects and resamples `input` so that it has exactly the CRS, extent
and resolution of `ref`, so the two can be combined cell by cell.

## Usage

``` r
raster_align(
  input,
  ref,
  output = NULL,
  method = "bilinear",
  nodata = NULL,
  normalised_sum = FALSE,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- ref:

  Path to the reference raster.

- output:

  Output path. Defaults to `<input>_aligned.tif`.

- method:

  Resampling method (default `"bilinear"`), see
  [`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md).

- nodata:

  Output NoData value. Defaults to the NoData value of `ref`, then of
  `input`.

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

## Details

Unlike the legacy `fRasterCompatible()`, the input is never overwritten
by default. If `input` already matches `ref` it is copied to `output`
unchanged.

## See also

Other raster:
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
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
coarse <- tempfile(fileext = ".tif")
raster_rescale(dem, 4, coarse, method = "average")
out <- tempfile(fileext = ".tif")
raster_align(coarse, ref = dem, output = out)
terra::compareGeom(terra::rast(out), terra::rast(dem))
#> [1] TRUE
```
