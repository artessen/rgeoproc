# Clip a raster to a polygon layer

Cuts a raster to the bounding box of a polygon layer and, optionally,
masks the cells outside the polygons. The output stays on the input
grid: the clipping window is snapped outwards to whole input cells, so
no resampling takes place.

## Usage

``` r
raster_clip(
  input,
  polygons,
  output = NULL,
  crop_to_cutline = FALSE,
  layer = NULL,
  nodata = NULL,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- polygons:

  Path to a polygon vector file (any OGR format), or an `sf` object.
  Reprojected to the raster CRS if needed.

- output:

  Output path. Defaults to `<input>_clip.tif`.

- crop_to_cutline:

  Logical. `FALSE` (default, faster) keeps every cell in the bounding
  box of `polygons`; `TRUE` also sets cells outside the polygons to
  NoData. Cells touched by a polygon boundary are kept.

- layer:

  Layer name, for multi-layer sources such as GeoPackages.

- nodata:

  NoData value for masked cells. Defaults to the input NoData value, or
  a type-appropriate value (`NaN` for floating point).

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
districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
out <- tempfile(fileext = ".tif")
raster_clip(dem, districts, out, crop_to_cutline = TRUE)
terra::rast(out)
#> class       : SpatRaster
#> size        : 34, 44, 1  (nrow, ncol, nlyr)
#> resolution  : 100, 100  (x, y)
#> extent      : 4000300, 4004700, 3000300, 3003700  (xmin, xmax, ymin, ymax)
#> coord. ref. : ETRS89-extended / LAEA Europe (EPSG:3035)
#> source      : file23626fa5f6e0.tif
#> name        : elevation
```
