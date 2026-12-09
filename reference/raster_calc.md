# Conditional raster calculator

Applies `A <operator> value` (or replaces by `value`) to the cells of
`A` that satisfy `A <condition> threshold`, optionally only inside
polygons. Cells that fail the condition, or lie outside `polygons`, keep
their value.

## Usage

``` r
raster_calc(
  input,
  output = NULL,
  operator = NULL,
  value = 0,
  condition = NULL,
  threshold = 0,
  polygons = NULL,
  layer = NULL,
  update_nodata = FALSE,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- input:

  Path to the input raster `A`.

- output:

  Output path. Defaults to `<input>_calc.tif`.

- operator:

  One of `"+"`, `"-"`, `"*"`, `"/"`, or `NULL` to replace the selected
  cells by `value`.

- value:

  A number, or the path to a raster `B` on the same grid as `A` (see
  [`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md)).

- condition:

  One of `"<"`, `"<="`, `">"`, `">="`, or `NULL` to update every cell.

- threshold:

  Numeric threshold used by `condition`.

- polygons:

  Optional polygon layer (path or `sf`) limiting the update. Cells
  touched by the polygons are included.

- layer:

  Layer name for `polygons`, if needed.

- update_nodata:

  Logical. Treat NoData cells of `A` as 0 (or as 1 when `operator` is
  `"*"` or `"/"`) so they are updated too?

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
if (FALSE) { # \dontrun{
# Double every cell below 0.5 inside a study area
raster_calc("in.tif", "out.tif", operator = "*", value = 2,
            condition = "<", threshold = 0.5, polygons = "aoi.gpkg")
} # }
```
