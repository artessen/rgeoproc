# Interpolate a raster to scattered points

Estimates the raster value at each point by nearest neighbour, inverse
distance weighting or automatic kriging, using the valid cell centres as
data. Kriging scales poorly with the number of cells: crop the raster to
the area of interest first.

## Usage

``` r
interp_raster_to_points(
  input,
  points,
  output,
  field = "value",
  method = "universal kriging",
  idp = 2,
  layer = NULL,
  overwrite = FALSE
)
```

## Arguments

- input:

  Path to the input raster (first band is used).

- points:

  Point layer (path or `sf`) to interpolate to.

- output:

  Output vector path.

- field:

  Name of the new attribute (default `"value"`).

- method:

  `"universal kriging"` (default, linear trend in x and y),
  `"ordinary kriging"`, `"idw"` or `"nearest"`.

- idp:

  Inverse distance power for `"idw"`.

- layer:

  Layer name for `points`, if needed.

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## See also

Other interpolation:
[`interp_points_to_raster()`](https://artessen.github.io/rgeoproc/reference/interp_points_to_raster.md)
