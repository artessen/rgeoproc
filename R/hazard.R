# Flood-hazard helpers.

#' Classify flood hazard from depth and velocity (H1 to H6)
#'
#' Combines flood depth and flow velocity into the six hazard classes of the
#' Australian flood-hazard vulnerability curves:
#'
#' * H1: relatively benign flow conditions, no vulnerability constraints.
#' * H2: unsafe for small vehicles.
#' * H3: unsafe for all vehicles, children and the elderly.
#' * H4: unsafe for all people and all vehicles.
#' * H5: unsafe for all people and vehicles; buildings require special
#'   engineering design and construction.
#' * H6: unconditionally dangerous; not suitable for development or evacuation
#'   access, all building types vulnerable to failure.
#'
#' Thresholds use depth \eqn{d} (m), velocity \eqn{v} (m/s) and the product
#' \eqn{dv} (m\eqn{^2}/s). Cells with \eqn{d = v = 0} get class 0.
#'
#' @param depth Flood depth in metres: a numeric vector, or a `SpatRaster`.
#' @param velocity Flow velocity in m/s, same shape as `depth`.
#' @return Integer hazard class (0 to 6, `NA` where an input is missing), as a
#'   vector or a `SpatRaster` matching the input.
#' @references McLuckie, D., Babister, M., Smith, G. and Thomson, R.: Updating
#'   national guidance on best practice flood risk management, Floodplain
#'   Management Australia National Conference.
#' @examples
#' hazard_depth_velocity(c(0, 0.2, 0.4, 1, 3, 5), c(0, 0.5, 0.5, 0.5, 0.5, 0.5))
#' @family hazard
#' @export
hazard_depth_velocity <- function(depth,
                                  velocity) {
  if (inherits(depth, "SpatRaster")) {
    return(terra::lapp(c(depth, velocity), hazard_depth_velocity))
  }
  d <- depth
  v <- velocity
  dv <- d * v
  h6 <- d > 4 | v > 4 | dv > 4
  h5 <- h6 | d > 2 | v > 2 | dv > 1
  h4 <- h5 | d > 1.2 | dv > 0.6
  h3 <- h4 | d > 0.5 | dv > 0.6
  h2 <- h3 | d > 0.3 | dv > 0.3
  h1 <- h2 | d > 0 | v > 0
  out <- as.integer(h1 + h2 + h3 + h4 + h5 + h6)
  out[is.na(d) | is.na(v)] <- NA_integer_
  out
}

#' Green-Ampt infiltration parameters from soil texture
#'
#' Classifies each cell into the twelve USDA texture classes from its clay,
#' sand and silt content (with 'soiltexture') and assigns the class Green-Ampt
#' parameters, averaging over classes when a cell lies on a class boundary.
#' Three GeoTIFFs are written:
#'
#' * `<prefix>_GreenAmpt_Kappa.tif`: saturated hydraulic conductivity.
#' * `<prefix>_GreenAmpt_Psi.tif`: wetting front soil suction head.
#' * `<prefix>_GreenAmpt_Theta.tif`: effective porosity.
#'
#' The parameter table follows the texture-class values commonly attributed to
#' Rawls et al. (1983), in which conductivity is in cm/h and suction head in
#' cm. That table has no silt class, so silt takes the silt loam values. Check
#' the units against that source before use: see the package `PORTING.md`
#' for the open question on units. All three rasters are held in memory.
#'
#' @param clay,sand,silt Paths to rasters on the same grid with clay, sand and
#'   silt content in percent (0 to 100). Each cell is rounded and adjusted to
#'   sum to 100.
#' @param prefix Output path prefix.
#' @inheritParams raster_compress
#' @return The three output paths, invisibly.
#' @references Rawls, W. J., Brakensiek, D. L. and Miller, N.: Green-Ampt
#'   infiltration parameters from soils data, J. Hydraul. Eng., 109, 62-70,
#'   1983.
#' @family hazard
#' @export
soil_green_ampt <- function(clay,
                            sand,
                            silt,
                            prefix,
                            gdal_options = gdal_co(predictor = 3),
                            overwrite = FALSE) {
  .need("soiltexture", "texture classification")
  r <- c(.as_rast(clay), .as_rast(sand), .as_rast(silt))
  names(r) <- c("CLAY", "SAND", "SILT")
  outs <- paste0(prefix, "_GreenAmpt_", c("Kappa", "Psi", "Theta"), ".tif")
  invisible(lapply(outs, .check_output, overwrite = overwrite))
  # Reading...
  df <- as.data.frame(r, cells = TRUE, na.rm = TRUE)
  if (max(df[, c("CLAY", "SAND", "SILT")]) <= 1) {
    stop("Texture rasters look like fractions (0-1); multiply them by 100.", call. = FALSE)
  }
  # Processing...
  # Round, then absorb the rounding residual in the largest fraction.
  tex <- round(as.matrix(df[, c("CLAY", "SAND", "SILT")]))
  fix <- rowSums(tex) - 100
  rows <- which(fix != 0)
  if (length(rows) > 0L) {
    idx <- cbind(rows, max.col(tex[rows, , drop = FALSE], ties.method = "first"))
    tex[idx] <- tex[idx] - fix[rows]
  }
  tex <- as.data.frame(tex)
  # USDA.TT class order: Cl SiCl SaCl ClLo SiClLo SaClLo Lo SiLo SaLo Si LoSa Sa
  # The source table has no silt class: silt (Si) takes the silt loam values.
  kappa <- c(0.03, 0.05, 0.06, 0.10, 0.10, 0.15, 0.34, 0.65, 1.09, 0.65, 2.99, 11.78)
  psi <- c(31.63, 29.22, 23.90, 20.88, 27.30, 21.85, 8.89, 16.68, 11.01, 16.68, 6.13, 4.95)
  theta <- c(0.385, 0.423, 0.321, 0.309, 0.432, 0.330, 0.434, 0.486, 0.412, 0.486, 0.401, 0.417)
  m <- soiltexture::TT.points.in.classes(tri.data = tex, class.sys = "USDA.TT")
  n <- rowSums(m)
  pars <- list(m %*% kappa / n, m %*% psi / n, m %*% theta / n)
  # Writing...
  for (i in seq_along(outs)) {
    out <- terra::rast(r[[1]])
    out[df$cell] <- as.vector(pars[[i]])
    .write_rast(out, outs[i], gdal_options, datatype = "FLT4S", overwrite = overwrite)
  }
  invisible(outs)
}
