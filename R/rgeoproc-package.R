#' rgeoproc: geoprocessing utilities for large raster, vector and NetCDF files
#'
#' File-to-file helpers for geospatial workflows on data larger than memory.
#' Every function reads from and writes to disk, returns the output path (or
#' table) invisibly, never overwrites an existing file unless
#' `overwrite = TRUE`, and writes compressed GeoTIFFs by default (see
#' [gdal_co()]).
#'
#' Function families:
#' * `raster_*`: clip, align, reproject, rescale, mosaic, overlay, calc,
#'   reclassify, rasterise, fill gaps, tile, polygonise, convert.
#' * `vector_*`: zonal statistics, geometry repair, neighbour gap filling,
#'   rings, reprojection.
#' * `nc_*`: clip, zonal statistics, temporal aggregation, CF time decoding,
#'   station-to-grid conversion.
#' * `interp_*`: kriging, IDW and nearest-neighbour interpolation.
#' * `hazard_depth_velocity()`, `soil_green_ampt()`: flood-hazard helpers.
#'
#' Optional system tools: GRASS GIS (>= 8) for [raster_watershed()] and
#' [raster_from_contours()], and CDO for [nc_zonal_stats_cdo()].
#'
#' @keywords internal
"_PACKAGE"
