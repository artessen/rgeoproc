# Depth of closed depressions in a DEM (GRASS GIS)

Fills the depressions of a DEM with GRASS `r.fill.dir` and returns the
fill depth (filled minus original elevation): a quick "bathtub"
screening of where runoff ponds and how deep it can get before spilling.
It ignores rainfall amount, infiltration and flow dynamics; use
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
for those.

## Usage

``` r
raster_depressions(
  dem,
  output,
  min_depth = 0,
  volume = FALSE,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- dem:

  Path to the DEM (projected CRS, metres).

- output:

  Output GeoTIFF path.

- min_depth:

  Depths below this value (m) are set to 0, to drop noise.

- volume:

  Logical. Also return a data frame with the total storage volume
  (m\\^3\\) and ponded area (m\\^2\\)?

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The output path (invisibly), or with `volume = TRUE` a list with
`output`, `volume_m3` and `area_m2`.

## See also

Other grass:
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md),
[`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md),
[`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs GRASS GIS (>= 8) and the rgrass package
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
raster_depressions(dem, tempfile(fileext = ".tif"), volume = TRUE)
} # }
```
