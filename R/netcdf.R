# NetCDF helpers. Gridded reading/writing uses terra; CF time decoding and
# low-level writing use ncdf4 and CFtime (both optional).

#' Decode the CF time axis of a NetCDF file
#'
#' Converts the time coordinate of a NetCDF file to ISO 8601 date-time
#' strings with 'CFtime', honouring the CF calendar (`standard`, `gregorian`,
#' `proleptic_gregorian`, `julian`, `noleap`/`365_day`, `all_leap`/`366_day`,
#' `360_day`). Also supports absolute axes such as `"day as %Y%m%d.%f"`.
#'
#' @param nc Path to a NetCDF file, or an open `ncdf4` handle.
#' @param time_name Name of the time dimension (default `"time"`).
#' @return A character vector of date-times, one per time step: `"YYYY-MM-DD"`
#'   when every step falls at midnight, `"YYYY-MM-DDThh:mm:ss"` otherwise.
#' @examples
#' if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
#'   nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#'   head(nc_time(nc))
#' }
#' @family netcdf
#' @export
nc_time <- function(nc,
                    time_name = "time") {
  .need("ncdf4", "reading NetCDF")
  if (is.character(nc)) {
    nc <- ncdf4::nc_open(.check_file(nc))
    on.exit(ncdf4::nc_close(nc), add = TRUE)
  }
  d <- nc$dim[[time_name]]
  if (is.null(d)) stop("No dimension '", time_name, "' in the file.", call. = FALSE)
  cal <- if (is.null(d$calendar) || !nzchar(d$calendar)) "standard" else d$calendar
  u <- strsplit(trimws(d$units), "\\s+")[[1]]
  if (length(u) >= 3 && u[2] == "as") {
    fmt <- sub("\\.%f$", "", u[length(u)])
    return(format(as.Date(sprintf("%.0f", floor(d$vals)), format = fmt)))
  }
  .need("CFtime", "CF time decoding")
  CFtime::as_timestamp(CFtime::CFtime(d$units, cal, as.vector(d$vals)))
}

# Open one NetCDF variable as a SpatRaster, defaulting CRS to EPSG:4326.
.nc_rast <- function(input,
                     var = NULL) {
  .check_file(input)
  if (is.null(var)) {
    s <- terra::sds(input)
    var <- if (length(s) > 0) names(s)[1] else ""
    if (!nzchar(var)) var <- terra::varnames(terra::rast(input))[1]
  }
  r <- if (tolower(tools::file_ext(input)) %in% c("nc", "nc4", "cdf", "netcdf")) {
    terra::rast(input, subds = var)
  } else {
    terra::rast(input)
  }
  if (!nzchar(terra::crs(r))) {
    message("No CRS found in '", basename(input), "'; assuming EPSG:4326.")
    terra::crs(r) <- "EPSG:4326"
  }
  attr(r, "rgeoproc_var") <- var
  r
}

#' Clip a NetCDF variable to polygons
#'
#' Crops a gridded NetCDF variable to the bounding box of a polygon layer
#' and, by default, masks the cells outside the polygons (cells touched by
#' the boundary are kept). Writes a compressed NetCDF-4 file. The grid must be
#' regular (e.g. after `cdo setgridtype,regular`).
#'
#' @param input Path to the input NetCDF file.
#' @param polygons Polygon layer (path or `sf`).
#' @param output Output path. Defaults to `<input>_clip.nc`.
#' @param var Variable name. Defaults to the first variable.
#' @param layer Layer name for `polygons`, if needed.
#' @param feature Optional row indices of `polygons` to use (default: all).
#' @param crop_to_cutline Logical. Mask cells outside the polygons?
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#' aoi <- sf::st_sf(geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 11, xmax = 13, ymin = 45, ymax = 47),
#'                                                 crs = sf::st_crs(4326))))
#' out <- nc_clip(nc, aoi, tempfile(fileext = ".nc"))
#' terra::rast(out)
#' @family netcdf
#' @export
nc_clip <- function(input,
                    polygons,
                    output = NULL,
                    var = NULL,
                    layer = NULL,
                    feature = NULL,
                    crop_to_cutline = TRUE,
                    overwrite = FALSE,
                    verbose = FALSE) {
  r <- .nc_rast(input, var)
  var <- attr(r, "rgeoproc_var")
  if (is.null(output)) output <- .default_output(input, "_clip", "nc")
  .check_output(output, overwrite)
  v <- .read_vector(polygons, layer)
  if (!is.null(feature)) v <- v[feature, ]
  v <- terra::vect(.match_crs(v, r, verbose))
  # Processing...
  out <- terra::crop(r, v, snap = "out")
  if (crop_to_cutline) out <- terra::mask(out, v, touches = TRUE)
  # Writing...
  terra::writeCDF(out, output, varname = var, unit = terra::units(r)[1],
                  longname = terra::longnames(r)[1], compression = 9, overwrite = overwrite)
  invisible(output)
}

#' Zonal statistics of a NetCDF time series over polygons
#'
#' For every polygon and time step, summarises the covered cells with
#' [exactextractr::exact_extract()] (partial cells weighted by their covered
#' fraction). Writes a CSV (attributes plus one column per time step) and a
#' GeoPackage with the same table. `input` may be several files on the same
#' grid (e.g. one file per month or year), stacked in the order given; it may
#' also be any raster format, not only NetCDF.
#'
#' @param polygons Polygon layer (path or `sf`).
#' @param input Path(s) to the NetCDF file(s), stacked in the order given.
#' @param output Output CSV path. Defaults to `<first input>_<fun>.csv`.
#' @param dates Optional labels, one per layer of the stacked input, used as
#'   column names (e.g. dates parsed from file names). By default the decoded
#'   time stamps, or the layer names when the files carry no time.
#' @param var Variable name. Defaults to the first variable.
#' @param fun Summary operation of `exact_extract()`, see [vector_zonal_stats()].
#' @param layer Layer name for `polygons`, if needed.
#' @param ncores Number of parallel processes (forked; 1 on Windows).
#' @inheritParams raster_compress
#' @return A data frame (polygon attributes plus one column per time step),
#'   invisibly.
#' @examples
#' if (requireNamespace("exactextractr", quietly = TRUE)) {
#'   nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#'   aoi <- sf::st_sf(id = 1, geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 11, xmax = 13,
#'                   ymin = 45, ymax = 47), crs = sf::st_crs(4326))))
#'   df <- nc_zonal_stats(aoi, nc, tempfile(fileext = ".csv"))
#'   df[, 1:4]
#' }
#' @family netcdf
#' @export
nc_zonal_stats <- function(polygons,
                           input,
                           output = NULL,
                           var = NULL,
                           fun = "mean",
                           dates = NULL,
                           layer = NULL,
                           ncores = 1,
                           overwrite = FALSE,
                           verbose = FALSE) {
  r <- do.call(c, lapply(input, .nc_rast, var = var))
  if (!is.null(dates) && length(dates) != terra::nlyr(r)) {
    stop("'dates' has ", length(dates), " labels for ", terra::nlyr(r), " layers.", call. = FALSE)
  }
  if (is.null(output)) output <- .default_output(input[1], paste0("_", fun), "csv")
  gpkg <- .default_output(output, "", "gpkg")
  .check_output(output, overwrite)
  .check_output(gpkg, overwrite)
  v <- .match_crs(.read_vector(polygons, layer), r, verbose)
  # Processing...
  tt <- terra::time(r)
  layer_names <- make.unique(names(r))
  names(r) <- paste0("layer_", seq_len(terra::nlyr(r)))
  res <- as.data.frame(.zonal(r, v, fun, ncores = ncores, verbose = verbose))
  names(res) <- if (!is.null(dates)) as.character(dates) else
    if (!anyNA(tt) && length(tt) == ncol(res)) as.character(tt) else layer_names
  out <- cbind(v, res)
  # Writing...
  .write_vector(out, gpkg, overwrite)
  df <- sf::st_drop_geometry(out)
  utils::write.csv(df, output, row.names = FALSE)
  invisible(df)
}

#' Zonal statistics of a NetCDF time series over one region, with CDO
#'
#' Masks the NetCDF variable to the union of `polygons` and computes one CDO
#' field statistic per time step. On lon-lat grids the statistics are weighted
#' by cell area; on projected grids cells are weighted equally.
#' Requires the `cdo` command-line tool.
#'
#' @inheritParams nc_zonal_stats
#' @param fun CDO field operator: `"fldmean"` (default), `"fldavg"`,
#'   `"fldmin"`, `"fldmax"`, `"fldrange"`, `"fldsum"`, `"fldstd"`,
#'   `"fldstd1"`, `"fldvar"`, `"fldvar1"`, or `"fldpctl,<p>"`.
#' @return A data frame with columns `time` and the variable, invisibly. Also
#'   written to `output`.
#' @examples
#' \dontrun{
#' # Needs the CDO command-line tool
#' nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#' aoi <- sf::st_sf(id = 1, geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 11, xmax = 13,
#'                 ymin = 45, ymax = 47), crs = sf::st_crs(4326))))
#' nc_zonal_stats_cdo(aoi, nc, tempfile(fileext = ".csv"))
#' }
#' @family netcdf
#' @export
nc_zonal_stats_cdo <- function(polygons,
                               input,
                               output = NULL,
                               var = NULL,
                               fun = "fldmean",
                               layer = NULL,
                               overwrite = FALSE,
                               verbose = FALSE) {
  .need_cmd("cdo")
  .need("ncdf4", "reading NetCDF")
  if (!grepl("^fld[a-z0-9]+(,[0-9.]+)?$", fun)) stop("'fun' must be a CDO fld* operator.", call. = FALSE)
  r <- .nc_rast(input, var)
  var <- attr(r, "rgeoproc_var")
  if (is.null(output)) output <- .default_output(input, paste0("_", sub(",", "", fun)), "csv")
  .check_output(output, overwrite)
  v <- .read_vector(polygons, layer)
  v <- sf::st_sf(geometry = sf::st_union(sf::st_make_valid(v)))
  clip <- tempfile(fileext = ".nc")
  stats <- tempfile(fileext = ".nc")
  on.exit(unlink(c(clip, stats)), add = TRUE)
  # Processing...
  nc_clip(input, v, clip, var = var, overwrite = TRUE, verbose = verbose)
  # terra writes a grid_mapping that CDO reads as a generic projection, which
  # makes fld* operators fall back to equal weights. Declare lon-lat grids
  # explicitly so CDO uses cell-area weights.
  setgrid <- NULL
  rc <- terra::rast(clip)
  if (terra::is.lonlat(rc)) {
    gdes <- tempfile(fileext = ".txt")
    on.exit(unlink(gdes), add = TRUE)
    writeLines(c("gridtype = lonlat", paste("xsize =", terra::ncol(rc)), paste("ysize =", terra::nrow(rc)),
                 paste("xfirst =", .num(terra::xFromCol(rc, 1))), paste("xinc =", .num(terra::res(rc)[1])),
                 paste("yfirst =", .num(terra::yFromRow(rc, 1))), paste("yinc =", .num(-terra::res(rc)[2]))),
               gdes)
    setgrid <- paste0("-setgrid,", gdes)
  }
  # CDO probes the grid file as a dataset first, printing harmless HDF5
  # diagnostics: capture its output and show it only on failure or if verbose.
  log <- suppressWarnings(system2("cdo", c("-f", "nc4c", "-z", "zip_9", fun, "-setctomiss,nan",
                                           setgrid, shQuote(clip), shQuote(stats)),
                                  stdout = TRUE, stderr = TRUE))
  status <- attr(log, "status")
  if (!is.null(status) && status != 0L) {
    stop("cdo ", fun, " failed:\n", paste(log, collapse = "\n"), call. = FALSE)
  }
  if (verbose) message(paste(log, collapse = "\n"))
  nc <- ncdf4::nc_open(stats)
  on.exit(ncdf4::nc_close(nc), add = TRUE, after = FALSE)
  df <- data.frame(time = nc_time(nc), value = as.vector(ncdf4::ncvar_get(nc, var)))
  names(df)[2] <- var
  utils::write.csv(df, output, row.names = FALSE)
  invisible(df)
}

#' Aggregate NetCDF files over time to rasters
#'
#' For each NetCDF file, summarises a variable over the time steps between
#' `start` and `end` (e.g. the maximum or the 99th percentile), writing a
#' GeoTIFF and optionally a point layer of cell centres.
#'
#' Unlike the legacy `fNetCDFtoRasterAggregate()`, missing values are ignored
#' (`na.rm = TRUE`) instead of being replaced by zero.
#'
#' @param files Character vector of NetCDF paths.
#' @param fun Aggregation: `"mean"`, `"sum"`, `"min"`, `"max"`, `"median"`,
#'   `"sd"` or `"quantile"`.
#' @param probs Probabilities for `fun = "quantile"`, e.g. `0.99`.
#' @param var Variable name. Defaults to the first variable of each file.
#' @param start,end Optional first and last date or date-time in ISO format
#'   (e.g. `"1991-02-01"`), inclusive, compared in the calendar of the file.
#' @param time_name Name of the time dimension.
#' @param out_dir Output directory. Defaults to each file's directory.
#' @param save_raster Logical. Write `<file>_<fun><probs>.tif`?
#' @param save_points Logical. Also write the cell centres with their values
#'   as `<file>_<fun><probs>.gpkg`?
#' @inheritParams raster_compress
#' @return The written paths, invisibly.
#' @examples
#' if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
#'   nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#'   out <- nc_aggregate_time(nc, fun = "max", start = "2001-01-01", out_dir = tempdir(),
#'                            overwrite = TRUE)
#'   terra::rast(out)
#' }
#' @family netcdf
#' @export
nc_aggregate_time <- function(files,
                              fun = "mean",
                              probs = NULL,
                              var = NULL,
                              start = NULL,
                              end = NULL,
                              time_name = "time",
                              out_dir = NULL,
                              save_raster = TRUE,
                              save_points = FALSE,
                              gdal_options = gdal_co(predictor = 3),
                              overwrite = FALSE) {
  fun <- match.arg(fun, c("mean", "sum", "min", "max", "median", "sd", "quantile"))
  if (fun == "quantile" && is.null(probs)) stop("Provide 'probs' for fun = 'quantile'.", call. = FALSE)
  written <- character(0)
  for (f in files) {
    r <- .nc_rast(f, var)
    # Processing...
    if (!is.null(start) || !is.null(end)) {
      # ISO strings compare chronologically; truncate to the precision of the bound.
      tt <- nc_time(f, time_name)
      if (length(tt) != terra::nlyr(r)) stop("Time axis and layers differ in '", f, "'.", call. = FALSE)
      keep <- rep(TRUE, length(tt))
      if (!is.null(start)) keep <- keep & substr(tt, 1, nchar(start)) >= start
      if (!is.null(end)) keep <- keep & substr(tt, 1, nchar(end)) <= end
      if (!any(keep)) stop("No time steps between start and end in '", f, "'.", call. = FALSE)
      r <- r[[which(keep)]]
    }
    agg <- if (fun == "quantile") {
      terra::app(r, function(x) stats::quantile(x, probs, na.rm = TRUE, names = FALSE))
    } else {
      terra::app(r, fun, na.rm = TRUE)
    }
    names(agg) <- paste0(fun, if (fun == "quantile") probs)
    # Writing...
    stem <- file.path(if (is.null(out_dir)) dirname(f) else out_dir,
                      paste0(basename(tools::file_path_sans_ext(f)), "_", fun,
                             if (fun == "quantile") paste(probs, collapse = "_")))
    if (save_raster) {
      .check_output(paste0(stem, ".tif"), overwrite)
      written <- c(written, .write_rast(agg, paste0(stem, ".tif"), gdal_options, overwrite = overwrite))
    }
    if (save_points) {
      p <- sf::st_as_sf(terra::as.points(agg, values = TRUE, na.rm = TRUE))
      written <- c(written, .write_vector(p, paste0(stem, ".gpkg"), overwrite))
    }
  }
  invisible(written)
}

#' Grid a station-based NetCDF time series
#'
#' Converts a NetCDF file whose variable is indexed by station and time (with
#' station coordinate variables) into a regular grid, averaging the stations
#' that fall in the same cell, and writes a NetCDF-4 file
#' `<file>_lonlat.nc` with dimensions `lon`, `lat`, `time` (or `x`, `y`, `time`
#' for a projected `crs`).
#'
#' @param files Character vector of NetCDF paths.
#' @param var Variable name. Defaults to the first variable.
#' @param x_name,y_name Names of the station coordinate variables.
#' @param time_name Name of the time dimension.
#' @param crs CRS of the station coordinates.
#' @param nrows,ncols Size of the output grid, which spans the stations.
#' @param out_dir Output directory. Defaults to each file's directory.
#' @inheritParams raster_compress
#' @return The written paths, invisibly.
#' @examples
#' if (requireNamespace("ncdf4", quietly = TRUE)) {
#'   # A small station file: 4 stations, 2 time steps
#'   st <- ncdf4::ncdim_def("stations", "", 1:4, create_dimvar = FALSE)
#'   tm <- ncdf4::ncdim_def("time", "days since 2000-01-01", 0:1, unlim = TRUE)
#'   vx <- ncdf4::ncvar_def("station_x_coordinate", "degrees_east", st)
#'   vy <- ncdf4::ncvar_def("station_y_coordinate", "degrees_north", st)
#'   vz <- ncdf4::ncvar_def("wl", "m", list(st, tm), missval = -9999)
#'   f <- tempfile(fileext = ".nc")
#'   nc <- ncdf4::nc_create(f, list(vz, vx, vy))
#'   ncdf4::ncvar_put(nc, vx, c(0.1, 0.2, 9.9, 9.8))
#'   ncdf4::ncvar_put(nc, vy, c(0.1, 0.2, 9.9, 9.8))
#'   ncdf4::ncvar_put(nc, vz, matrix(c(1, 3, 10, 10, 2, 4, 20, 20), 4))
#'   ncdf4::nc_close(nc)
#'   out <- nc_stations_to_grid(f, nrows = 2, ncols = 2, out_dir = tempdir(), overwrite = TRUE)
#'   terra::rast(out)
#' }
#' @family netcdf
#' @export
nc_stations_to_grid <- function(files,
                                var = NULL,
                                x_name = "station_x_coordinate",
                                y_name = "station_y_coordinate",
                                time_name = "time",
                                crs = "EPSG:4326",
                                nrows = 180,
                                ncols = 360,
                                out_dir = NULL,
                                overwrite = FALSE,
                                verbose = FALSE) {
  .need("ncdf4", "reading and writing NetCDF")
  written <- character(0)
  for (f in files) {
    output <- file.path(if (is.null(out_dir)) dirname(f) else out_dir,
                        paste0(basename(tools::file_path_sans_ext(f)), "_lonlat.nc"))
    .check_output(output, overwrite)
    # Reading...
    nc <- ncdf4::nc_open(.check_file(f))
    if (is.null(var)) var <- names(nc$var)[1]
    x <- as.vector(ncdf4::ncvar_get(nc, x_name))
    y <- as.vector(ncdf4::ncvar_get(nc, y_name))
    vals <- ncdf4::ncvar_get(nc, var, collapse_degen = FALSE)
    tdim <- nc$dim[[time_name]]
    vinfo <- nc$var[[var]]
    ncdf4::nc_close(nc)
    if (length(dim(vals)) != 2L) stop("'", var, "' must have exactly two dimensions (station, time).", call. = FALSE)
    if (dim(vals)[1] != length(x)) vals <- t(vals)
    # Processing...
    pts <- terra::vect(cbind(x, y), crs = crs)
    tmpl <- terra::rast(terra::ext(pts), nrows = nrows, ncols = ncols, crs = crs)
    geo <- terra::is.lonlat(tmpl)
    dx <- ncdf4::ncdim_def(if (geo) "lon" else "x", if (geo) "degrees_east" else "m",
                           terra::xFromCol(tmpl, seq_len(ncols)), longname = if (geo) "longitude" else "x")
    dy <- ncdf4::ncdim_def(if (geo) "lat" else "y", if (geo) "degrees_north" else "m",
                           terra::yFromRow(tmpl, seq_len(nrows)), longname = if (geo) "latitude" else "y")
    dt <- ncdf4::ncdim_def(time_name, tdim$units, tdim$vals, unlim = TRUE,
                           calendar = if (is.null(tdim$calendar)) NA else tdim$calendar,
                           longname = tdim$longname)
    vdef <- ncdf4::ncvar_def(var, vinfo$units, list(dx, dy, dt), missval = NA, longname = vinfo$longname,
                             prec = "double", compression = 9)
    if (file.exists(output)) unlink(output)
    out <- ncdf4::nc_create(output, vdef, force_v4 = TRUE)
    # Writing...
    for (j in seq_len(ncol(vals))) {
      .msg(verbose, "time step ", j, "/", ncol(vals))
      pts$z <- vals[, j]
      g <- terra::rasterize(pts, tmpl, field = "z", fun = "mean")
      ncdf4::ncvar_put(out, vdef, t(terra::as.matrix(g, wide = TRUE)),
                       start = c(1, 1, j), count = c(-1, -1, 1))
    }
    ncdf4::ncatt_put(out, 0, "Conventions", "CF-1.8")
    ncdf4::nc_close(out)
    written <- c(written, output)
  }
  invisible(written)
}

#' Write a climate4R grid object to NetCDF
#'
#' Converts a `climate4R` grid (as returned by `loadeR::loadGridData()`) with
#' dimensions lon, lat and time to a CF NetCDF-4 file. Time stamps are set at
#' the middle of each start/end interval, in days since 1970-01-01.
#'
#' @param grid A climate4R grid list with `Data`, `xyCoords`, `Dates` and
#'   `Variable` elements.
#' @param output Output NetCDF path.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' if (requireNamespace("ncdf4", quietly = TRUE)) {
#'   grid <- list(Data = array(1:24, c(2, 3, 4)), xyCoords = list(x = 1:4, y = 1:3),
#'                Dates = list(start = paste0("2000-01-0", 1:2, " 00:00:00 GMT"),
#'                             end = paste0("2000-01-0", 2:3, " 00:00:00 GMT")),
#'                Variable = structure(list(varName = "tas"), units = "K",
#'                                     description = "air temperature"))
#'   attr(grid$Data, "dimensions") <- c("time", "lat", "lon")
#'   out <- griddata_to_nc(grid, tempfile(fileext = ".nc"))
#'   terra::rast(out)
#' }
#' @family netcdf
#' @export
griddata_to_nc <- function(grid,
                           output,
                           overwrite = FALSE) {
  .need("ncdf4", "writing NetCDF")
  .check_output(output, overwrite)
  if (file.exists(output)) unlink(output)
  # Processing...
  # climate4R stamps look like "2000-01-01 00:00:00 GMT": split off the zone.
  tz <- utils::tail(strsplit(grid$Dates$start[1], " ")[[1]], 1)
  if (grepl("^[0-9:.-]+$", tz)) tz <- "UTC"
  strip <- function(x) sub("\\s+[A-Za-z][A-Za-z0-9_/+-]*$", "", x)
  t0 <- as.POSIXct(strip(grid$Dates$start), tz = tz)
  t1 <- as.POSIXct(strip(grid$Dates$end), tz = tz)
  days <- floor((as.numeric(t0) + as.numeric(t1)) / 2 / 86400)
  dx <- ncdf4::ncdim_def("lon", "degrees_east", grid$xyCoords$x, longname = "longitude")
  dy <- ncdf4::ncdim_def("lat", "degrees_north", grid$xyCoords$y, longname = "latitude")
  dt <- ncdf4::ncdim_def("time", "days since 1970-01-01", days, unlim = TRUE,
                         calendar = "gregorian", longname = "time (centre of the averaging interval)")
  vname <- grid$Variable$varName
  vdef <- ncdf4::ncvar_def(vname, attr(grid$Variable, "units"), list(dx, dy, dt), missval = NA,
                           longname = attr(grid$Variable, "description"), prec = "double",
                           compression = 9)
  dims <- attr(grid$Data, "dimensions")
  if (!all(c("lon", "lat", "time") %in% dims) || length(dims) != 3L) {
    stop("grid$Data must have exactly the dimensions lon, lat and time.", call. = FALSE)
  }
  data <- aperm(grid$Data, match(c("lon", "lat", "time"), dims))
  # Writing...
  nc <- ncdf4::nc_create(output, vdef, force_v4 = TRUE)
  on.exit(ncdf4::nc_close(nc), add = TRUE)
  ncdf4::ncatt_put(nc, "lon", "standard_name", "longitude")
  ncdf4::ncatt_put(nc, "lat", "standard_name", "latitude")
  ncdf4::ncatt_put(nc, "time", "standard_name", "time")
  ncdf4::ncvar_put(nc, vdef, data)
  if (!is.null(attr(grid$Variable, "longname"))) {
    ncdf4::ncatt_put(nc, vname, "long_name", attr(grid$Variable, "longname"))
  }
  if (!is.null(attr(grid$Data, "climatology:fun"))) {
    ncdf4::ncatt_put(nc, vname, "climatology_fun", attr(grid$Data, "climatology:fun"))
  }
  ncdf4::ncatt_put(nc, 0, "Conventions", "CF-1.8")
  for (a in c("dataset", "source", "URL")) {
    if (!is.null(attr(grid, a))) ncdf4::ncatt_put(nc, 0, a, attr(grid, a))
  }
  invisible(output)
}
