# Delineate catchments and streams from a DEM (GRASS GIS)

Runs GRASS `r.watershed` on a DEM and writes the catchments (polygons)
and the stream network (lines). With `points`, also delineates the
upstream catchment of each point (`r.water.outlet`) and the streams
inside it.

## Usage

``` r
raster_watershed(
  dem,
  out_dir = dirname(dem),
  points = NULL,
  flow = c("MFD", "SFD"),
  threshold = 10000,
  fill_sinks = FALSE,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- dem:

  Path to the DEM raster (projected CRS recommended).

- out_dir:

  Output directory. Defaults to the DEM's directory.

- points:

  Optional point layer (path or `sf`) of outlets.

- flow:

  Flow routing: `"MFD"` (multiple flow direction, default) or `"SFD"`
  (single flow direction, D8).

- threshold:

  Minimum size of an exterior watershed basin, in cells.

- fill_sinks:

  Logical. Fill depressions with `r.fill.dir` first?

- overwrite:

  Logical. Replace existing outputs?

- verbose:

  Logical. Show GRASS messages?

## Value

A named character vector of output paths, invisibly:
`<dem>_catchments.gpkg`, `<dem>_streams.gpkg` and, for each point `i`,
`<dem>_catchment_<i>.gpkg` and `<dem>_streams_<i>.gpkg`.

## See also

Other grass:
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md),
[`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md),
[`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs GRASS GIS (>= 8) and the rgrass package
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
raster_watershed(dem, out_dir = tempfile(), threshold = 50)
} # }
```
