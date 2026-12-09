# Internal helpers shared by all rgeoproc functions. Not exported.

#' Default GDAL creation options for GeoTIFF outputs
#'
#' DEFLATE-compressed, BigTIFF-safe, multi-threaded GeoTIFF creation options,
#' used as the default `gdal_options` of every function that writes a raster.
#'
#' GDAL compression and warping use all CPU cores by default. Set
#' `options(rgeoproc.threads = 2)` (or any number, or `"ALL_CPUS"`) to limit
#' them, e.g. on shared machines.
#'
#' @param predictor GDAL `PREDICTOR` value: 1 (none), 2 (horizontal
#'   differencing, good for integers) or 3 (floating point).
#' @param zlevel DEFLATE compression level (1 to 9).
#' @return A character vector of `KEY=VALUE` creation options.
#' @examples
#' gdal_co()
#' gdal_co(predictor = 3)
#' @export
gdal_co <- function(predictor = 1,
                    zlevel = 9) {
  c(paste0("NUM_THREADS=", .threads()), "BIGTIFF=IF_SAFER", "COMPRESS=DEFLATE",
    paste0("PREDICTOR=", predictor), paste0("ZLEVEL=", zlevel), "TILED=YES")
}

# Number of GDAL threads: option rgeoproc.threads, default all cores.
.threads <- function() as.character(getOption("rgeoproc.threads", "ALL_CPUS"))

# Reading...
.msg <- function(verbose, ...) if (isTRUE(verbose)) message(...)

.need <- function(pkg, why = NULL) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("Package '", pkg, "' is required", if (!is.null(why)) paste0(" for ", why),
         ". Install it with install.packages('", pkg, "').", call. = FALSE)
  }
  invisible(TRUE)
}

.need_cmd <- function(cmd) {
  if (!nzchar(Sys.which(cmd))) {
    stop("Command-line tool '", cmd, "' was not found on the PATH.", call. = FALSE)
  }
  invisible(TRUE)
}

# Build an output path next to `input`, replacing its extension.
.default_output <- function(input,
                            suffix,
                            ext = NULL) {
  if (is.null(ext)) ext <- tools::file_ext(input)
  paste0(tools::file_path_sans_ext(input), suffix, if (nzchar(ext)) ".", ext)
}

.check_output <- function(output,
                          overwrite) {
  if (file.exists(output) && !isTRUE(overwrite)) {
    stop("'", output, "' already exists. Use overwrite = TRUE to replace it.", call. = FALSE)
  }
  dir.create(dirname(output), showWarnings = FALSE, recursive = TRUE)
  invisible(output)
}

.check_file <- function(path) {
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    stop("File not found: '", path, "'.", call. = FALSE)
  }
  invisible(path)
}

.as_rast <- function(x, ...) {
  if (inherits(x, "SpatRaster")) return(x)
  .check_file(x)
  terra::rast(x, ...)
}

.read_vector <- function(x,
                         layer = NULL) {
  if (inherits(x, "sf")) return(x)
  if (inherits(x, "SpatVector")) return(sf::st_as_sf(x))
  .check_file(x)
  # st_read rather than read_sf: read_sf needs the tibble package, which sf only suggests.
  if (is.null(layer)) sf::st_read(x, quiet = TRUE) else sf::st_read(x, layer = layer, quiet = TRUE)
}

# Writing...
.write_vector <- function(x,
                          output,
                          overwrite = FALSE) {
  .check_output(output, overwrite)
  if (file.exists(output)) {
    # A shapefile is several files: remove all siblings.
    stem <- tools::file_path_sans_ext(output)
    if (tolower(tools::file_ext(output)) == "shp") {
      unlink(Sys.glob(paste0(stem, ".", c("shp", "shx", "dbf", "prj", "cpg", "qpj"))))
    } else {
      unlink(output)
    }
  }
  sf::write_sf(x, output, quiet = TRUE)
  invisible(output)
}

# Transform an sf object to the CRS of a SpatRaster when they differ.
.match_crs <- function(v,
                       r,
                       verbose = FALSE) {
  rcrs <- sf::st_crs(terra::crs(r))
  if (is.na(sf::st_crs(v))) {
    warning("Vector has no CRS; assuming it matches the raster.", call. = FALSE)
    sf::st_crs(v) <- rcrs
  } else if (sf::st_crs(v) != rcrs) {
    .msg(verbose, "Reprojecting vector to the raster CRS.")
    v <- sf::st_transform(v, rcrs)
  }
  v
}

# NoData value of a file-backed raster as stored on disk (NULL if none).
.nodata <- function(path,
                    band = 1) {
  info <- sf::gdal_utils("info", path, options = "-json", quiet = TRUE)
  js <- regmatches(info, regexpr('"noDataValue"\\s*:\\s*[^,}\\n]+', info))
  if (length(js) == 0L) return(NULL)
  val <- trimws(sub('"noDataValue"\\s*:\\s*', "", js))
  val <- gsub('"', "", val)
  if (val %in% c("NaN", "nan")) return("nan")
  if (is.infinite(suppressWarnings(as.numeric(val)))) {
    # +-Inf is not portable as a NoData flag across GDAL drivers.
    return(if (as.numeric(val) < 0) "-3.40282e+38" else "3.40282e+38")
  }
  val
}

# A sensible NoData value for a GDAL data type when the source has none.
.nodata_for_type <- function(datatype) {
  switch(datatype,
         INT1U = "255", INT1S = "-128", INT2S = "-32768", INT2U = "65535",
         INT4S = "-2147483648", INT4U = "4294967295",
         "nan")
}

.datatype <- function(path) terra::datatype(terra::rast(path))[1]

.resampling_methods <- c("near", "bilinear", "cubic", "cubicspline", "lanczos",
                         "average", "rms", "mode", "max", "min", "med", "q1", "q3", "sum")

.check_method <- function(method) {
  if (!method %in% .resampling_methods) {
    stop("Unknown resampling method '", method, "'. Use one of: ",
         paste(.resampling_methods, collapse = ", "), ".", call. = FALSE)
  }
  method
}

.co_args <- function(gdal_options) as.vector(rbind("-co", gdal_options))

.gdal <- function(util,
                  source,
                  destination,
                  options,
                  verbose = FALSE) {
  ok <- sf::gdal_utils(util, source, destination, options = options, quiet = !isTRUE(verbose))
  if (!isTRUE(ok) && !file.exists(destination)) {
    stop("GDAL ", util, " failed for '", paste(source, collapse = ", "), "'.", call. = FALSE)
  }
  invisible(destination)
}

# Write a SpatRaster to a GeoTIFF with the package-wide creation options.
.write_rast <- function(x,
                        output,
                        gdal_options = gdal_co(),
                        datatype = NULL,
                        NAflag = NULL,
                        overwrite = FALSE) {
  args <- list(x = x, filename = output, overwrite = overwrite, gdal = gdal_options)
  if (!is.null(datatype)) args$datatype <- datatype
  if (!is.null(NAflag)) args$NAflag <- NAflag
  do.call(terra::writeRaster, args)
  invisible(output)
}

# Run a block of GRASS GIS commands in a throw-away location whose CRS is taken
# from `georef` (any raster or vector file GDAL/OGR can read).
.with_grass <- function(georef,
                        code,
                        verbose = FALSE) {
  .need("rgrass", "GRASS GIS operations")
  gisbase <- Sys.getenv("GRASS_GISBASE")
  if (!nzchar(gisbase)) {
    .need_cmd("grass")
    gisbase <- system2("grass", "--config path", stdout = TRUE)[1]
  }
  db <- tempfile("rgeoproc_grass_")
  dir.create(db)
  old_gisrc <- Sys.getenv("GISRC")
  on.exit({
    try(rgrass::unlink_.gislock(), silent = TRUE)
    try(rgrass::unset.GIS_LOCK(), silent = TRUE)
    unlink(db, recursive = TRUE)
    if (nzchar(old_gisrc)) Sys.setenv(GISRC = old_gisrc)
  }, add = TRUE)
  # The location has no CRS until g.proj runs, so initGRASS warns: silence it.
  suppressWarnings(suppressMessages(rgrass::initGRASS(gisBase = gisbase, home = db, gisDbase = db,
                                     location = "rgeoproc", mapset = "PERMANENT",
                                     override = TRUE, remove_GISRC = TRUE)))
  rgrass::execGRASS("g.proj", flags = c("c", "quiet"), georef = georef,
                    ignore.stderr = !verbose)
  force(code)
}

.g <- function(cmd,
               flags = "quiet",
               ...,
               verbose = FALSE) {
  rgrass::execGRASS(cmd, flags = flags, ..., ignore.stderr = !isTRUE(verbose))
}

# Full-precision numeric formatting for GDAL command-line arguments.
.num <- function(x) sprintf("%.17g", x)

# exact_extract over polygons, optionally split across forked workers. Each
# worker re-opens the raster from disk, as SpatRaster pointers are not fork-safe.
.zonal <- function(r,
                   v,
                   fun,
                   weights = NULL,
                   quantiles = NULL,
                   ncores = 1,
                   verbose = FALSE) {
  .need("exactextractr", "zonal statistics")
  run <- function(ri, wi, vi) {
    exactextractr::exact_extract(ri, vi, fun = fun, weights = wi, quantiles = quantiles,
                                 progress = verbose)
  }
  if (.Platform$OS.type == "windows") ncores <- 1
  if (ncores <= 1 || nrow(v) < 2) return(run(r, weights, v))
  chunks <- split(seq_len(nrow(v)), cut(seq_len(nrow(v)), min(ncores, nrow(v)), labels = FALSE))
  src <- terra::sources(r)
  wsrc <- if (is.null(weights)) NULL else terra::sources(weights)
  res <- parallel::mclapply(chunks, function(ix) {
    run(terra::rast(src), if (is.null(wsrc)) NULL else terra::rast(wsrc), v[ix, ])
  }, mc.cores = ncores)
  bad <- vapply(res, inherits, logical(1), "try-error")
  if (any(bad)) stop("Parallel zonal statistics failed: ", res[[which(bad)[1]]], call. = FALSE)
  if (is.data.frame(res[[1]])) do.call(rbind, res) else unlist(res, use.names = FALSE)
}
