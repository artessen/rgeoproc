# Block maxima and per-cell extreme value fitting.

#' Block maxima (or minima, sums, means) of NetCDF time series
#'
#' Aggregates a gridded NetCDF time series into one layer per block (calendar
#' year or month), e.g. the annual maxima used by [raster_return_levels()].
#' Blocks are taken from the decoded CF time axis ([nc_time()]), so
#' non-standard calendars are honoured. Several files covering consecutive
#' periods of the same variable can be given at once.
#'
#' Incomplete blocks (e.g. a partial first or last year) are kept as they
#' are: drop them before fitting extremes, since a maximum over a partial
#' block is biased low.
#'
#' @param files Character vector of NetCDF paths on the same grid.
#' @param output Output GeoTIFF path (one layer per block, named after it).
#' @param block `"year"` (default) or `"month"`.
#' @param fun `"max"` (default), `"min"`, `"sum"` or `"mean"`.
#' @param var Variable name. Defaults to the first variable.
#' @param time_name Name of the time dimension.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
#'   nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
#'   out <- nc_block_maxima(nc, tempfile(fileext = ".tif"))
#'   names(terra::rast(out))
#' }
#' @family extremes
#' @export
nc_block_maxima <- function(files,
                            output,
                            block = c("year", "month"),
                            fun = c("max", "min", "sum", "mean"),
                            var = NULL,
                            time_name = "time",
                            gdal_options = gdal_co(predictor = 3),
                            overwrite = FALSE) {
  block <- match.arg(block)
  fun <- match.arg(fun)
  .check_output(output, overwrite)
  # Reading...
  rs <- lapply(files, .nc_rast, var = var)
  tt <- unlist(lapply(files, nc_time, time_name = time_name))
  r <- do.call(c, rs)
  if (length(tt) != terra::nlyr(r)) stop("Time axis and number of layers differ.", call. = FALSE)
  # Processing...
  idx <- substr(tt, 1, if (block == "year") 4 else 7)
  out <- terra::tapp(r, idx, fun = fun, na.rm = TRUE)
  names(out) <- sort(unique(idx))
  .write_rast(out, output, gdal_options, overwrite = overwrite)
}

# Fit a GEV to one cell's block maxima and return location, scale, shape
# (xi, positive = heavy tail), n, status and the return levels.
.gev_cell <- function(x,
                      probs,
                      method,
                      min_years) {
  nrp <- length(probs)
  out <- rep(NA_real_, 5 + nrp)
  x <- x[is.finite(x)]
  n <- length(x)
  out[4] <- n
  if (n < min_years) { out[5] <- 1; return(out) }
  if (stats::var(x) == 0) { out[5] <- 2; return(out) }
  fit <- tryCatch({
    if (method == "lmoments") {
      p <- lmom::pelgev(lmom::samlmu(x))
      # lmom uses Hosking's shape k = -xi.
      list(par = c(p[[1]], p[[2]], -p[[3]]), rl = lmom::quagev(probs, p))
    } else {
      f <- extRemes::fevd(x, type = "GEV", method = "MLE")
      par <- f$results$par[c("location", "scale", "shape")]
      list(par = unname(par), rl = as.numeric(extRemes::return.level(f, 1 / (1 - probs))))
    }
  }, error = function(e) NULL)
  if (is.null(fit) || any(!is.finite(fit$par)) || any(!is.finite(fit$rl))) {
    out[5] <- 3
    return(out)
  }
  out[1:3] <- fit$par
  out[5] <- 0
  out[5 + seq_len(nrp)] <- fit$rl
  out
}

#' Return levels from block maxima, fitted per cell (GEV)
#'
#' Fits a stationary generalised extreme value (GEV) distribution to the
#' block maxima of every cell of a multi-layer raster (one layer per block,
#' typically one per year, e.g. from [nc_block_maxima()]) and writes one
#' return-level raster per return period, plus a diagnostics raster.
#' Processing is block-wise with [terra::app()], so global grids need no
#' tiling.
#'
#' The return level \eqn{z_T} for return period \eqn{T} (in units of the
#' block, i.e. years for annual maxima) is the GEV quantile at non-exceedance
#' probability \eqn{1 - 1/T}.
#'
#' **Assumptions to report with the results.** The fit is stationary and
#' assumes independent, identically distributed maxima. Return levels far
#' beyond the record length are extrapolations governed mainly by the shape
#' parameter, the least well estimated one: treat periods beyond about twice
#' the record as indicative, and report the record length, the block, the
#' method and the shape parameter alongside any return level.
#'
#' @param input Multi-layer raster (path or `SpatRaster`), one layer per
#'   block maximum.
#' @param return_periods Numeric vector of return periods (in blocks), e.g.
#'   `c(10, 50, 100)`.
#' @param out_dir Output directory.
#' @param prefix File name prefix. Defaults to the input file name.
#' @param method `"lmoments"` (default; L-moments with 'lmom', fast and robust
#'   for short records) or `"mle"` (maximum likelihood with 'extRemes',
#'   slower).
#' @param min_years Minimum number of valid maxima for a fit (default 20).
#' @param bounds Optional length-2 vector `c(lower, upper)` clamping return
#'   levels for variables with physical bounds (e.g. 0 to 100 for an index in
#'   percent). Clamped cells are flagged in the diagnostics.
#' @param ncores Number of cores used by [terra::app()].
#' @inheritParams raster_compress
#' @return Invisibly, a named character vector of the written paths:
#'   `RP<T>` for each return period and `diagnostics` for
#'   `<prefix>_gev_diagnostics.tif`. Its layers are `location`, `scale`,
#'   `shape` (\eqn{\xi}; positive means a heavy, unbounded upper tail,
#'   negative a bounded one), `n` (valid maxima), `status` (0 fitted, 1 too
#'   few maxima, 2 constant series, 3 fit failed) and `clamped` (1 if any
#'   return level was clamped to `bounds`).
#' @references Hosking, J. R. M.: L-moments: analysis and estimation of
#'   distributions using linear combinations of order statistics, J. R. Stat.
#'   Soc. B, 52, 105-124, 1990.
#' @examples
#' if (requireNamespace("lmom", quietly = TRUE)) {
#'   am <- system.file("extdata", "wind_annual_max.tif", package = "rgeoproc")
#'   rl <- raster_return_levels(am, c(10, 100), out_dir = tempfile(), prefix = "wind")
#'   terra::rast(rl[["RP100"]])
#'   terra::rast(rl[["diagnostics"]])[["shape"]]
#' }
#' @family extremes
#' @export
raster_return_levels <- function(input,
                                 return_periods,
                                 out_dir,
                                 prefix = NULL,
                                 method = c("lmoments", "mle"),
                                 min_years = 20,
                                 bounds = NULL,
                                 ncores = 1,
                                 gdal_options = gdal_co(predictor = 3),
                                 overwrite = FALSE,
                                 verbose = FALSE) {
  method <- match.arg(method)
  .need(if (method == "lmoments") "lmom" else "extRemes", "GEV fitting")
  stopifnot(is.numeric(return_periods), all(return_periods > 1))
  if (!is.null(bounds)) stopifnot(length(bounds) == 2, bounds[1] < bounds[2])
  r <- .as_rast(input)
  if (terra::nlyr(r) < min_years) {
    warning("input has ", terra::nlyr(r), " layers, fewer than min_years = ", min_years,
            ": every cell will be NA.", call. = FALSE)
  }
  if (is.null(prefix)) {
    prefix <- if (is.character(input)) basename(tools::file_path_sans_ext(input)) else "gev"
  }
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  rp_paths <- file.path(out_dir, paste0(prefix, "_RP", return_periods, ".tif"))
  diag_path <- file.path(out_dir, paste0(prefix, "_gev_diagnostics.tif"))
  invisible(lapply(c(rp_paths, diag_path), .check_output, overwrite = overwrite))
  probs <- 1 - 1 / return_periods
  # Processing...
  .msg(verbose, "Fitting GEV (", method, ") to ", terra::ncell(r), " cells...")
  fitted <- terra::app(r, .gev_cell, probs = probs, method = method, min_years = min_years,
                       cores = ncores, filename = tempfile(fileext = ".tif"))
  rl <- fitted[[5 + seq_along(return_periods)]]
  clamped <- fitted[[1]] * 0
  if (!is.null(bounds)) {
    clamped <- terra::app((rl < bounds[1]) | (rl > bounds[2]), "max", na.rm = TRUE)
    rl <- terra::clamp(rl, bounds[1], bounds[2], values = TRUE)
  }
  # Writing...
  for (i in seq_along(return_periods)) {
    .write_rast(rl[[i]], rp_paths[i], gdal_options, overwrite = overwrite)
  }
  diag <- c(fitted[[1:5]], terra::mask(clamped, fitted[[5]], maskvalues = c(1, 2, 3)))
  names(diag) <- c("location", "scale", "shape", "n", "status", "clamped")
  .write_rast(diag, diag_path, gdal_options, overwrite = overwrite)
  invisible(stats::setNames(c(rp_paths, diag_path),
                            c(paste0("RP", return_periods), "diagnostics")))
}
