# Damage functions and risk integration.

#' Tropical cyclone wind damage (Emanuel sigmoid impact function)
#'
#' Converts wind speed into a damage fraction with the idealised impact
#' function proposed by Emanuel (2011),
#' \deqn{f = \frac{v_n^3}{1 + v_n^3}, \quad
#' v_n = \frac{\max(V - V_{thresh}, 0)}{V_{half} - V_{thresh}},}
#' so that there is no damage below \eqn{V_{thresh}}, half damage at
#' \eqn{V_{half}} and complete damage asymptotically. With `exposure`, the
#' fraction is multiplied by the exposed value.
#'
#' The defaults (\eqn{V_{thresh} = 25.7} m/s, \eqn{V_{half} = 74.7} m/s) are
#' the uncalibrated global default of Eberenz et al. (2021), for 1-minute
#' sustained wind speed. \eqn{V_{half}} varies strongly between regions: use a
#' calibrated value where one exists.
#'
#' @param wind Wind speed in the units of `v_thresh` and `v_half`: numeric
#'   vector, `SpatRaster` or raster path.
#' @param exposure Optional exposed value, same shape as `wind`.
#' @param v_thresh,v_half Threshold and half-damage wind speeds.
#' @param output Optional output GeoTIFF path when inputs are rasters.
#' @inheritParams raster_compress
#' @return Damage fraction (0 to 1), or damage in exposure units: a vector,
#'   a `SpatRaster`, or the output path (invisibly) when `output` is given.
#' @references Emanuel, K.: Global warming effects on U.S. hurricane damage,
#'   Weather Clim. Soc., 3, 261-268, \doi{10.1175/WCAS-D-11-00007.1}, 2011.
#'
#'   Eberenz, S., Lüthi, S. and Bresch, D. N.: Regional tropical cyclone
#'   impact functions for globally consistent risk assessments, Nat. Hazards
#'   Earth Syst. Sci., 21, 393-415, \doi{10.5194/nhess-21-393-2021}, 2021.
#' @examples
#' hazard_damage_wind(c(20, 25.7, 50, 74.7, 100))
#' @family risk
#' @export
hazard_damage_wind <- function(wind,
                               exposure = NULL,
                               v_thresh = 25.7,
                               v_half = 74.7,
                               output = NULL,
                               gdal_options = gdal_co(predictor = 3),
                               overwrite = FALSE) {
  stopifnot(v_half > v_thresh)
  f <- function(w) {
    vn <- pmax(w - v_thresh, 0) / (v_half - v_thresh)
    vn^3 / (1 + vn^3)
  }
  if (is.numeric(wind) && !inherits(wind, "SpatRaster")) {
    d <- f(wind)
    return(if (is.null(exposure)) d else d * exposure)
  }
  # Processing...
  w <- .as_rast(wind)
  d <- terra::app(w, f)
  if (!is.null(exposure)) {
    e <- .as_rast(exposure)
    if (!terra::compareGeom(w, e, stopOnError = FALSE)) {
      stop("'exposure' is not on the grid of 'wind'; use raster_align() first.", call. = FALSE)
    }
    d <- d * e
  }
  if (is.null(output)) return(d)
  .check_output(output, overwrite)
  .write_rast(d, output, gdal_options, overwrite = overwrite)
}

#' Expected annual damage from return-period damage layers
#'
#' Integrates damage over annual exceedance probability, cell by cell, with
#' the trapezoidal rule. Given damages \eqn{D_i} for return periods
#' \eqn{T_i} (annual exceedance probabilities \eqn{p_i = 1/T_i}), the
#' expected annual damage is
#' \deqn{EAD = \sum_i \frac{D_i + D_{i+1}}{2} (p_i - p_{i+1})}
#' over consecutive probabilities, plus the optional tail terms below. No
#' curve is fitted.
#'
#' Tails are a modelling choice and must be reported with the result:
#'
#' * **Frequent side.** By default no damage is counted for events more
#'   frequent than the shortest return period. With `p_zero` (e.g. the annual
#'   probability of the protection standard), damage is taken to fall
#'   linearly to zero between the most frequent event and `p_zero`.
#' * **Rare side.** `tail = "truncate"` (default) counts nothing beyond the
#'   longest return period, a lower bound. `tail = "constant"` adds
#'   \eqn{D_{max} \cdot p_{min}}, i.e. holds the damage of the rarest event
#'   for all rarer events.
#'
#' @param damage Damage layers, one per return period: a character vector
#'   of raster paths or a multi-layer `SpatRaster`, in the same order as
#'   `return_periods`.
#' @param return_periods Return periods in years.
#' @param output Optional output GeoTIFF path.
#' @param p_zero Optional annual exceedance probability at which damage
#'   becomes zero (must exceed \eqn{1/\min(T)}).
#' @param tail `"truncate"` or `"constant"`, see Details.
#' @inheritParams raster_compress
#' @return A `SpatRaster` of expected annual damage, or the output path
#'   (invisibly) when `output` is given. Units are damage units per year.
#' @examples
#' d <- terra::rast(nrows = 1, ncols = 1, nlyrs = 3, vals = c(10, 50, 100))
#' terra::values(risk_ead(d, c(10, 100, 1000)))
#' @family risk
#' @export
risk_ead <- function(damage,
                     return_periods,
                     output = NULL,
                     p_zero = NULL,
                     tail = c("truncate", "constant"),
                     gdal_options = gdal_co(predictor = 3),
                     overwrite = FALSE) {
  tail <- match.arg(tail)
  r <- if (is.character(damage)) terra::rast(lapply(damage, .as_rast)) else damage
  if (terra::nlyr(r) != length(return_periods)) stop("One damage layer per return period is needed.", call. = FALSE)
  if (anyDuplicated(return_periods) || any(return_periods <= 1)) stop("Return periods must be distinct and > 1.", call. = FALSE)
  ord <- order(return_periods)
  r <- r[[ord]]
  p <- 1 / return_periods[ord]
  if (!is.null(p_zero) && p_zero <= p[1]) stop("'p_zero' must be larger than 1/min(return_periods).", call. = FALSE)
  # Processing...
  ead_cell <- function(d) {
    if (anyNA(d)) return(NA_real_)
    e <- sum((d[-1] + d[-length(d)]) / 2 * (p[-length(p)] - p[-1]))
    if (!is.null(p_zero)) e <- e + d[1] / 2 * (p_zero - p[1])
    if (tail == "constant") e <- e + d[length(d)] * p[length(p)]
    e
  }
  out <- terra::app(r, ead_cell)
  names(out) <- "ead"
  if (is.null(output)) return(out)
  .check_output(output, overwrite)
  .write_rast(out, output, gdal_options, overwrite = overwrite)
}
