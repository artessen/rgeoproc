# Interpolate scattered points to a raster

Interpolates an attribute of a point layer onto a regular grid by
nearest neighbour, inverse distance weighting or automatic (ordinary or
universal) kriging.

## Usage

``` r
interp_points_to_raster(
  points,
  field,
  output,
  ref = NULL,
  method = "universal kriging",
  idp = 2,
  layer = NULL,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- points:

  Point layer (path or `sf`).

- field:

  Attribute to interpolate, or an R expression of attributes such as
  `"log(zinc)"`.

- output:

  Output GeoTIFF path.

- ref:

  Optional reference raster defining the output grid. If `NULL`, a grid
  is derived from the point spacing (median distance between distinct x
  and y coordinates), which suits points on an irregular grid.

- method:

  `"universal kriging"` (default, linear trend in x and y),
  `"ordinary kriging"`, `"idw"` or `"nearest"`.

- idp:

  Inverse distance power for `"idw"`.

- layer:

  Layer name for `points`, if needed.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## See also

Other interpolation:
[`interp_raster_to_points()`](https://artessen.github.io/rgeoproc/reference/interp_raster_to_points.md)
