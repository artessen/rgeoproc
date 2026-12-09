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

## Examples

``` r
if (requireNamespace("gstat", quietly = TRUE)) {
  dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
  gauges <- system.file("extdata", "gauges.gpkg", package = "rgeoproc")
  out <- tempfile(fileext = ".gpkg")
  interp_raster_to_points(dem, gauges, out, field = "elevation", method = "nearest")
  head(sf::st_read(out, quiet = TRUE))
}
#> Simple feature collection with 6 features and 2 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 4000126 ymin: 3000022 xmax: 4003493 ymax: 3003644
#> Projected CRS: ETRS89-extended / LAEA Europe
#>   rain_mm elevation                    geom
#> 1    58.9     111.3 POINT (4003493 3000742)
#> 2    45.3     117.5 POINT (4002783 3001643)
#> 3    58.3     112.5 POINT (4000701 3000560)
#> 4    55.5     104.7 POINT (4001429 3000022)
#> 5    40.9     125.5 POINT (4002777 3002407)
#> 6    48.6     145.9 POINT (4000126 3003644)
```
