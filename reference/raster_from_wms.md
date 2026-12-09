# Download a WMS layer as a GeoTIFF

Requests one layer of an OGC Web Map Service over a bounding box and
writes it as a GeoTIFF. GDAL fetches the image in tiles of `block_size`
pixels, so large areas at fine resolution work without one huge GetMap
request. Use a service format that carries data values (e.g.
`"image/geotiff"`) rather than a rendered picture (`"image/png"`) when
the values matter.

## Usage

``` r
raster_from_wms(
  url,
  layer,
  bbox,
  output,
  res = NULL,
  size = NULL,
  crs = "EPSG:4326",
  version = "1.3.0",
  format = "image/geotiff",
  style = "",
  time = NULL,
  extra = list(),
  bands = 1,
  datatype = "Float32",
  block_size = 1024,
  bbox_order = NULL,
  gdal_options = gdal_co(),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- url:

  Service endpoint, e.g. `"https://example.org/geoserver/wms"`. Any
  query string is dropped; use `extra` for vendor parameters.

- layer:

  Layer name (the `LAYERS` parameter).

- bbox:

  Bounding box `c(xmin, ymin, xmax, ymax)` in `crs` units.

- output:

  Output GeoTIFF path.

- res:

  Cell size in `crs` units (one or two values). Alternatively give
  `size`.

- size:

  Image size in pixels, `c(ncol, nrow)`.

- crs:

  CRS of the request (default `"EPSG:4326"`).

- version:

  WMS version (default `"1.3.0"`).

- format:

  Image format requested from the server.

- style:

  Style name (`STYLES` parameter); empty for the default.

- time:

  Optional `TIME` value, e.g. `"2020-01-01"`.

- extra:

  Named list of further vendor parameters appended to every request,
  e.g. `list(SEASON = "S1")`.

- bands:

  Number of bands returned by the server.

- datatype:

  GDAL data type of the returned image, e.g. `"Float32"`, `"Byte"`.

- block_size:

  Tile size, in pixels, of each request.

- bbox_order:

  Axis order of the `BBOX` request parameter, as GDAL's `BBoxOrder`:
  `"xyXY"` (x/longitude first) or `"yxYX"` (y/latitude first). By
  default `"yxYX"` for a geographic `crs` with WMS 1.3.0, which follows
  the EPSG latitude-longitude axis order, and `"xyXY"` otherwise. Set it
  explicitly for projected CRSs whose EPSG definition puts northing
  first.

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

The terms of use of each service apply, including any limit on bulk
downloads.

## See also

Other raster:
[`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md),
[`raster_assign_crs()`](https://artessen.github.io/rgeoproc/reference/raster_assign_crs.md),
[`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md),
[`raster_centroids()`](https://artessen.github.io/rgeoproc/reference/raster_centroids.md),
[`raster_clip()`](https://artessen.github.io/rgeoproc/reference/raster_clip.md),
[`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md),
[`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md),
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
# Needs network access to a WMS server
raster_from_wms("https://ows.terrestris.de/osm/service", "OSM-WMS",
                c(12.3, 45.4, 12.4, 45.5), tempfile(fileext = ".tif"),
                res = 0.0005, format = "image/png", bands = 3, datatype = "Byte")
} # }
```
