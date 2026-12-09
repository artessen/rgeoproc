# Interpolate a DEM from contour lines (GRASS GIS)

Interpolates a surface from contour lines with GRASS `v.surf.rst`
(regularised spline with tension).

## Usage

``` r
raster_from_contours(
  contours,
  field,
  output,
  ref = NULL,
  res = NULL,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- contours:

  Path to a line vector file of contours.

- field:

  Name of the elevation attribute of `contours`.

- output:

  Output GeoTIFF path.

- ref:

  Optional reference raster: the output takes its extent and resolution
  (it must share the CRS of `contours`).

- res:

  Output resolution in map units, required when `ref` is `NULL`.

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

Other grass:
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md),
[`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md),
[`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs GRASS GIS (>= 8) and the rgrass package
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
contours <- sf::st_as_sf(terra::as.contour(terra::rast(dem), nlevels = 10))
cf <- tempfile(fileext = ".gpkg")
sf::st_write(contours, cf, quiet = TRUE)
raster_from_contours(cf, "level", tempfile(fileext = ".tif"), ref = dem)
} # }
```
