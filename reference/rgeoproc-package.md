# rgeoproc: geoprocessing utilities for large raster, vector and NetCDF files

File-to-file helpers for geospatial workflows on data larger than
memory. Every function reads from and writes to disk, returns the output
path (or table) invisibly, never overwrites an existing file unless
`overwrite = TRUE`, and writes compressed GeoTIFFs by default (see
[`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md)).

## Details

Function families:

- `raster_*`: clip, align, reproject, rescale, mosaic, overlay, calc,
  reclassify, rasterise, fill gaps, tile, polygonise, convert.

- `vector_*`: zonal statistics, geometry repair, neighbour gap filling,
  rings, reprojection.

- `nc_*`: clip, zonal statistics, temporal aggregation, CF time
  decoding, station-to-grid conversion.

- `interp_*`: kriging, IDW and nearest-neighbour interpolation.

- [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md),
  [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md):
  flood-hazard helpers.

Optional system tools: GRASS GIS (\>= 8) for
[`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)
and
[`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md),
and CDO for
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md).

## See also

Useful links:

- <https://github.com/artessen/rgeoproc>

- <https://artessen.github.io/rgeoproc/>

- Report bugs at <https://github.com/artessen/rgeoproc/issues>

## Author

**Maintainer**: Arthur Hrast Essenfelder
<38455491+artessen@users.noreply.github.com> \[copyright holder\]
