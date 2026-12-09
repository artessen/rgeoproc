# Deprecated aliases keeping the legacy R_raster function names and argument
# names working for one release. Each warns once per session.

.legacy_env <- new.env(parent = emptyenv())

.legacy <- function(old,
                    new) {
  if (is.null(.legacy_env[[old]])) {
    .legacy_env[[old]] <- TRUE
    warning("'", old, "()' is deprecated; use '", new, "()' instead. ",
            "Legacy aliases overwrite existing outputs and will be removed in rgeoproc 0.2.0.",
            call. = FALSE)
  }
}

.or_null <- function(x) if (missing(x)) NULL else x

#' Deprecated legacy R_raster functions
#'
#' The functions of the original R_raster script collection, kept as thin
#' wrappers around their rgeoproc replacements so that existing scripts keep
#' running. Each warns once per session and, like the original scripts,
#' overwrites existing outputs. They will be removed in rgeoproc 0.2.0.
#'
#' | Legacy | Replacement |
#' |---|---|
#' | `fRasterAssignProjection` | [raster_assign_crs()] |
#' | `fRasterCalculator` | [raster_calc()] |
#' | `fRasterClip` | [raster_clip()] |
#' | `fRasterCompatible` | [raster_align()] |
#' | `fRasterCompress` | [raster_compress()] |
#' | `fRasterDEMtoWatershed` | [raster_watershed()] |
#' | `fRasterExtractCentroids` | [raster_centroids()] |
#' | `fRasterExtractGrid` | [raster_grid()] |
#' | `fRasterFillNulls` | [raster_fill_gaps()] |
#' | `fRasterFromContourLines` | [raster_from_contours()] |
#' | `fRasterFromIrregularPoints` | [interp_points_to_raster()] |
#' | `fRasterMask` | [raster_mask_binary()] |
#' | `fRasterMosaic` | [raster_mosaic()] |
#' | `fRasterNullFromValue` | [raster_value_to_nodata()] |
#' | `fRasterNullToValue` | [raster_nodata_to_value()] |
#' | `fRasterOverlay` | [raster_overlay()] |
#' | `fRasterReclassify` | [raster_reclassify()] |
#' | `fRasterReproject` | [raster_reproject()] |
#' | `fRasterScaleResample` | [raster_rescale()] |
#' | `fRasterTiles` | [raster_tiles()] |
#' | `fRasterToIrregularPoints` | [interp_raster_to_points()] |
#' | `fRasterToXYZ` | [raster_to_xyz()] |
#' | `fRasterize`, `fFasterize` | [raster_rasterize()] |
#' | `fPolygonize` | [raster_polygonize()] |
#' | `fVectorZonalStats` | [vector_zonal_stats()] |
#' | `fVectorFixGeometry` | [vector_fix_geometry()] |
#' | `fVectorFillInMissingData` | [vector_fill_missing()] |
#' | `fVectorCreateRingAroundPolygon` | [vector_ring()] |
#' | `fVectorReproject` | [vector_reproject()] |
#' | `fNetCDFClip` | [nc_clip()] |
#' | `nctime_get` | [nc_time()] |
#' | `fNetCDF_ZonalStats` | [nc_zonal_stats()] |
#' | `fNetCDF_ZonalStatsCDO` | [nc_zonal_stats_cdo()] |
#' | `fNetCDFtoRasterAggregate` | [nc_aggregate_time()] |
#' | `fNetCDFfromStationToLonlat` | [nc_stations_to_grid()] |
#' | `fGridDataToNetCDF` | [griddata_to_nc()] |
#' | `fCombineDepthVelocity` | [hazard_depth_velocity()] |
#' | `fGreenAmptParametersFromSoilTexture` | [soil_green_ampt()] |
#'
#' Arguments keep their legacy names and meanings; see the replacement
#' function for details.
#'
#' @name rgeoproc-deprecated
#' @keywords internal
NULL

#' @rdname rgeoproc-deprecated
#' @export
fRasterAssignProjection <- function(rasterInput, projection) {
  .legacy("fRasterAssignProjection", "raster_assign_crs")
  raster_assign_crs(rasterInput, projection)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterCalculator <- function(rasterInput, rasterOutput, shpPolygon = NULL, operatorType = NULL,
                              operatorValue = 0, thresholdType = NULL, thresholdValue = 0,
                              updateNoData = FALSE) {
  .legacy("fRasterCalculator", "raster_calc")
  raster_calc(rasterInput, rasterOutput, operator = operatorType, value = operatorValue,
              condition = thresholdType, threshold = thresholdValue, polygons = shpPolygon,
              update_nodata = updateNoData, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterClip <- function(rasterInput, rasterOutput, vectorPolygon, crop_to_cutline = FALSE,
                        tiles = FALSE, verbose = FALSE) {
  .legacy("fRasterClip", "raster_clip")
  raster_clip(rasterInput, vectorPolygon, .or_null(rasterOutput), crop_to_cutline = crop_to_cutline,
              overwrite = TRUE, verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterCompatible <- function(rasterInput, rasterRef, rasterOutput, dstnodata,
                              resampling_method = "bilinear", normalisedSum = FALSE) {
  .legacy("fRasterCompatible", "raster_align")
  inplace <- missing(rasterOutput)
  out <- if (inplace) tempfile(fileext = ".tif") else rasterOutput
  raster_align(rasterInput, rasterRef, out, method = resampling_method, nodata = .or_null(dstnodata),
               normalised_sum = normalisedSum, overwrite = TRUE)
  if (inplace) {
    file.copy(out, rasterInput, overwrite = TRUE)
    unlink(out)
  }
  invisible(if (inplace) rasterInput else out)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterCompress <- function(rasterInput, rasterOutput) {
  .legacy("fRasterCompress", "raster_compress")
  raster_compress(rasterInput, .or_null(rasterOutput), overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterDEMtoWatershed <- function(rasterDEM, shpPoints = NULL, flowMethod = "MFD",
                                  threshold = 10000, removeSinks = FALSE) {
  .legacy("fRasterDEMtoWatershed", "raster_watershed")
  raster_watershed(rasterDEM, points = shpPoints, flow = flowMethod, threshold = threshold,
                   fill_sinks = removeSinks, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterExtractCentroids <- function(rasterInput, sfOutput = NULL) {
  .legacy("fRasterExtractCentroids", "raster_centroids")
  raster_centroids(rasterInput, sfOutput, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterExtractGrid <- function(rasterInput, sfOutput = NULL, values = FALSE, dissolve = FALSE) {
  .legacy("fRasterExtractGrid", "raster_grid")
  raster_grid(rasterInput, sfOutput, values = values, dissolve = dissolve, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterFillNulls <- function(rasterInput, rasterOutput, shpPolygon = NULL, method = "wmean",
                             fillDistance = 3, thresholdDistance = 3) {
  .legacy("fRasterFillNulls", "raster_fill_gaps")
  raster_fill_gaps(rasterInput, rasterOutput, method = tolower(method), distance = fillDistance,
                   step = thresholdDistance, polygons = shpPolygon, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterFromContourLines <- function(shpContourLines, shpColName, rasterOutput, rasterReference = NULL) {
  .legacy("fRasterFromContourLines", "raster_from_contours")
  if (is.null(rasterReference)) stop("raster_from_contours() needs 'ref' or 'res'.", call. = FALSE)
  raster_from_contours(shpContourLines, shpColName, rasterOutput, ref = rasterReference, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterFromIrregularPoints <- function(vectorInput, rasterOutput, fieldname, rasterReference = NULL,
                                       method = "universal kriging", idp = 2) {
  .legacy("fRasterFromIrregularPoints", "interp_points_to_raster")
  interp_points_to_raster(vectorInput, fieldname, rasterOutput, ref = rasterReference,
                          method = method, idp = idp, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterMask <- function(rasterInput, rasterOutput, asPolygon = FALSE, nullAsZero = FALSE) {
  .legacy("fRasterMask", "raster_mask_binary")
  raster_mask_binary(rasterInput, rasterOutput, as_polygon = asPolygon, null_as_zero = nullAsZero,
                     overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterMosaic <- function(rasterInput, rasterOutput) {
  .legacy("fRasterMosaic", "raster_mosaic")
  raster_mosaic(rasterInput, rasterOutput, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterNullFromValue <- function(rasterInput, rasterOutput, nullValue = 0) {
  .legacy("fRasterNullFromValue", "raster_value_to_nodata")
  raster_value_to_nodata(rasterInput, .or_null(rasterOutput), nullValue, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterNullToValue <- function(rasterInput, rasterOutput, nullValue = 0) {
  .legacy("fRasterNullToValue", "raster_nodata_to_value")
  raster_nodata_to_value(rasterInput, .or_null(rasterOutput), nullValue, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterOverlay <- function(rasterInput, rasterOutput, forceCompatibility = FALSE) {
  .legacy("fRasterOverlay", "raster_overlay")
  raster_overlay(rasterInput, rasterOutput, align = forceCompatibility, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterReclassify <- function(rasterInput, rasterOutput, rcl, include.lowest = FALSE, right = TRUE) {
  .legacy("fRasterReclassify", "raster_reclassify")
  raster_reclassify(rasterInput, rasterOutput, rcl, include_lowest = include.lowest, right = right,
                    overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterReproject <- function(rasterInput, rasterOutput, projection, method = "near",
                             normalisedSum = FALSE) {
  .legacy("fRasterReproject", "raster_reproject")
  raster_reproject(rasterInput, projection, .or_null(rasterOutput), method = method,
                   normalised_sum = normalisedSum, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterScaleResample <- function(rasterInput, rasterOutput, scale, resampling_method = "bilinear") {
  .legacy("fRasterScaleResample", "raster_rescale")
  raster_rescale(rasterInput, scale, rasterOutput, method = resampling_method, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterTiles <- function(rasterInput, nXtiles = 2, nYtiles = 2, vectorGrid = FALSE, verbose = FALSE) {
  .legacy("fRasterTiles", "raster_tiles")
  raster_tiles(rasterInput, nXtiles, nYtiles, grid = vectorGrid, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterToIrregularPoints <- function(rasterInput, shpOutput, shpPoints, method = "universal kriging",
                                     idp = 2) {
  .legacy("fRasterToIrregularPoints", "interp_raster_to_points")
  interp_raster_to_points(rasterInput, shpPoints, shpOutput, method = method, idp = idp, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterToXYZ <- function(rasterInput, xyzOutput, asCSV = FALSE) {
  .legacy("fRasterToXYZ", "raster_to_xyz")
  out <- if (asCSV) .default_output(xyzOutput, "", "csv") else xyzOutput
  raster_to_xyz(rasterInput, out, csv = asCSV, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fRasterize <- function(shpPolygon, rasterOutput, burnValue = 1, rasterReference) {
  .legacy("fRasterize", "raster_rasterize")
  raster_rasterize(shpPolygon, rasterReference, rasterOutput, burn = burnValue, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fFasterize <- function(vectorPolygon, rasterOutput, burnValue = 1, rasterReference, verbose = FALSE) {
  .legacy("fFasterize", "raster_rasterize")
  raster_rasterize(vectorPolygon, rasterReference, rasterOutput, burn = burnValue, overwrite = TRUE,
                   verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fPolygonize <- function(rasterInput, shpPolygon, fieldname = "DN") {
  .legacy("fPolygonize", "raster_polygonize")
  raster_polygonize(rasterInput, shpPolygon, fieldname, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fVectorZonalStats <- function(vectorInput, rasterInput, vectorOutput, layer = NULL, out_fieldname = "Z",
                              fFun = "mean", vWeights = NULL, parallel = FALSE, nCores = 1,
                              verbose = FALSE) {
  .legacy("fVectorZonalStats", "vector_zonal_stats")
  ext <- tools::file_ext(vectorInput)
  out <- if (missing(vectorOutput)) NULL else paste0(vectorOutput, ".", ext)
  vector_zonal_stats(vectorInput, rasterInput, out, fun = fFun, field = out_fieldname,
                     weights = vWeights, layer = layer, ncores = if (parallel) nCores else 1,
                     overwrite = TRUE, verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fVectorFixGeometry <- function(vectorInput, v.clean = FALSE) {
  .legacy("fVectorFixGeometry", "vector_fix_geometry")
  vector_fix_geometry(vectorInput, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fVectorFillInMissingData <- function(vectorInput, vectorOutput, fieldname, fFun = "mean", layer = NULL,
                                     checkSpatialAutocorrelation = FALSE, verbose = FALSE) {
  .legacy("fVectorFillInMissingData", "vector_fill_missing")
  out <- if (missing(vectorOutput)) NULL else paste0(vectorOutput, ".", tools::file_ext(vectorInput))
  vector_fill_missing(vectorInput, fieldname, out, fun = fFun, layer = layer,
                      check_autocorrelation = checkSpatialAutocorrelation, overwrite = TRUE,
                      verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fVectorCreateRingAroundPolygon <- function(vectorInput, width, vectorOutput) {
  .legacy("fVectorCreateRingAroundPolygon", "vector_ring")
  out <- if (missing(vectorOutput)) NULL else paste0(vectorOutput, ".shp")
  vector_ring(vectorInput, width, out, ncores = parallel::detectCores(), overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fVectorReproject <- function(vectorInput, projection) {
  .legacy("fVectorReproject", "vector_reproject")
  vector_reproject(vectorInput, projection, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fNetCDFClip <- function(ncInput, varName = NULL, vectorPolygon, layer = NULL, feature = NULL,
                        ncOutput, crop_to_cutline = TRUE, verbose = FALSE) {
  .legacy("fNetCDFClip", "nc_clip")
  nc_clip(ncInput, vectorPolygon, .or_null(ncOutput), var = varName, layer = layer, feature = feature,
          crop_to_cutline = crop_to_cutline, overwrite = TRUE, verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
nctime_get <- function(ncFile) {
  .legacy("nctime_get", "nc_time")
  matrix(nc_time(ncFile))
}

#' @rdname rgeoproc-deprecated
#' @export
fNetCDF_ZonalStats <- function(vectorInput, NetCDFInput, varName = NULL, layer = NULL, csvOutput = NULL,
                               fFun = "mean", parallel = FALSE, nCores = NULL, verbose = FALSE) {
  .legacy("fNetCDF_ZonalStats", "nc_zonal_stats")
  nc_zonal_stats(vectorInput, NetCDFInput, csvOutput, var = varName, fun = fFun, layer = layer,
                 ncores = if (parallel && !is.null(nCores)) nCores else 1, overwrite = TRUE,
                 verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fNetCDF_ZonalStatsCDO <- function(vectorInput, NetCDFInput, varName = NULL, layer = NULL, csvOutput,
                                  fFun = "fldmean", verbose = FALSE) {
  .legacy("fNetCDF_ZonalStatsCDO", "nc_zonal_stats_cdo")
  nc_zonal_stats_cdo(vectorInput, NetCDFInput, .or_null(csvOutput), var = varName, fun = fFun,
                     layer = layer, overwrite = TRUE, verbose = verbose)
}

#' @rdname rgeoproc-deprecated
#' @export
fNetCDFtoRasterAggregate <- function(sFilesNC, funAggregate, parAggregate = NULL, varName = NULL,
                                     dateInitial = NULL, dateFinal = NULL, saveAsSHP = FALSE,
                                     saveAsTIF = TRUE) {
  .legacy("fNetCDFtoRasterAggregate", "nc_aggregate_time")
  nc_aggregate_time(sFilesNC, funAggregate, probs = parAggregate, var = varName, start = dateInitial,
                    end = dateFinal, save_raster = saveAsTIF, save_points = saveAsSHP, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fNetCDFfromStationToLonlat <- function(sFilesNC, xCoord = "station_x_coordinate",
                                       yCoord = "station_y_coordinate", timeName = "time",
                                       varName = NULL, crsEPSG = "EPSG:4326", nRows = 180, nCols = 360) {
  .legacy("fNetCDFfromStationToLonlat", "nc_stations_to_grid")
  if (identical(crsEPSG, "+init=epsg:4326")) crsEPSG <- "EPSG:4326"
  nc_stations_to_grid(sFilesNC, var = varName, x_name = xCoord, y_name = yCoord, time_name = timeName,
                      crs = crsEPSG, nrows = nRows, ncols = nCols, overwrite = TRUE)
}

#' @rdname rgeoproc-deprecated
#' @export
fGridDataToNetCDF <- function(grid, ncFile, overwrite = FALSE) {
  .legacy("fGridDataToNetCDF", "griddata_to_nc")
  griddata_to_nc(grid, ncFile, overwrite = overwrite)
}

#' @rdname rgeoproc-deprecated
#' @export
fCombineDepthVelocity <- function(floodDepth, flowVelocity) {
  .legacy("fCombineDepthVelocity", "hazard_depth_velocity")
  hazard_depth_velocity(floodDepth, flowVelocity)
}

#' @rdname rgeoproc-deprecated
#' @export
fGreenAmptParametersFromSoilTexture <- function(rasterClay, rasterSand, rasterSilt, rasterOutput) {
  .legacy("fGreenAmptParametersFromSoilTexture", "soil_green_ampt")
  soil_green_ampt(rasterClay, rasterSand, rasterSilt, rasterOutput, overwrite = TRUE)
}
