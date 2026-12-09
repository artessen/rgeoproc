# Point <-> grid interpolation with gstat / automap (both optional).

.interp_methods <- c("universal kriging", "ordinary kriging", "idw", "nearest")

.interp_method <- function(method) {
  legacy <- c("inverse distance weighting" = "idw", "nearest neighbour" = "nearest")
  if (method %in% names(legacy)) method <- legacy[[method]]
  match.arg(method, .interp_methods)
}

# Interpolate `formula` from `data` (sf points) to `newdata` (sf points).
.interpolate <- function(formula,
                         data,
                         newdata,
                         method,
                         idp) {
  add_xy <- function(p) {
    xy <- sf::st_coordinates(p)
    p$x <- xy[, 1]
    p$y <- xy[, 2]
    p
  }
  data <- add_xy(data)
  newdata <- add_xy(newdata)
  if (method %in% c("idw", "nearest")) {
    .need("gstat", "inverse distance and nearest neighbour interpolation")
    res <- gstat::idw(formula, data, newdata, idp = if (method == "nearest") 1 else idp,
                      nmax = if (method == "nearest") 1 else Inf, debug.level = 0)
  } else {
    .need("automap", "kriging")
    if (method == "universal kriging") formula <- stats::update(formula, . ~ x + y)
    res <- automap::autoKrige(formula, data, newdata, debug.level = 0)$krige_output
  }
  res$var1.pred
}

#' Interpolate scattered points to a raster
#'
#' Interpolates an attribute of a point layer onto a regular grid by nearest
#' neighbour, inverse distance weighting or automatic (ordinary or universal)
#' kriging.
#'
#' @param points Point layer (path or `sf`).
#' @param field Attribute to interpolate, or an R expression of attributes
#'   such as `"log(zinc)"`.
#' @param output Output GeoTIFF path.
#' @param ref Optional reference raster defining the output grid. If `NULL`,
#'   a grid is derived from the point spacing (median distance between
#'   distinct x and y coordinates), which suits points on an irregular grid.
#' @param method `"universal kriging"` (default, linear trend in x and y),
#'   `"ordinary kriging"`, `"idw"` or `"nearest"`.
#' @param idp Inverse distance power for `"idw"`.
#' @param layer Layer name for `points`, if needed.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' if (requireNamespace("gstat", quietly = TRUE)) {
#'   gauges <- system.file("extdata", "gauges.gpkg", package = "rgeoproc")
#'   dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#'   out <- tempfile(fileext = ".tif")
#'   interp_points_to_raster(gauges, "rain_mm", out, ref = dem, method = "idw")
#'   terra::rast(out)
#' }
#' @family interpolation
#' @export
interp_points_to_raster <- function(points,
                                    field,
                                    output,
                                    ref = NULL,
                                    method = "universal kriging",
                                    idp = 2,
                                    layer = NULL,
                                    gdal_options = gdal_co(predictor = 3),
                                    overwrite = FALSE) {
  method <- .interp_method(method)
  .check_output(output, overwrite)
  p <- .read_vector(points, layer)
  if (!all(sf::st_geometry_type(p) == "POINT")) stop("'points' must be a POINT layer.", call. = FALSE)
  if (is.null(ref)) {
    xy <- sf::st_coordinates(p)
    ux <- sort(unique(xy[, 1]))
    uy <- sort(unique(xy[, 2]))
    rs <- c(stats::median(diff(ux)), stats::median(diff(uy)))
    tmpl <- terra::rast(xmin = min(ux) - rs[1] / 2, xmax = max(ux) + rs[1] / 2,
                        ymin = min(uy) - rs[2] / 2, ymax = max(uy) + rs[2] / 2,
                        resolution = rs, crs = sf::st_crs(p)$wkt)
  } else {
    tmpl <- terra::rast(.as_rast(ref))
    p <- .match_crs(p, tmpl)
  }
  cells <- sf::st_as_sf(as.data.frame(terra::xyFromCell(tmpl, seq_len(terra::ncell(tmpl)))),
                        coords = c("x", "y"), crs = sf::st_crs(p))
  pred <- .interpolate(stats::as.formula(paste(field, "~ 1")), p, cells, method, idp)
  terra::values(tmpl) <- pred
  .write_rast(tmpl, output, gdal_options, overwrite = overwrite)
}

#' Interpolate a raster to scattered points
#'
#' Estimates the raster value at each point by nearest neighbour, inverse
#' distance weighting or automatic kriging, using the valid cell centres as
#' data. Kriging scales poorly with the number of cells: crop the raster to the
#' area of interest first.
#'
#' @param input Path to the input raster (first band is used).
#' @param points Point layer (path or `sf`) to interpolate to.
#' @param output Output vector path.
#' @param field Name of the new attribute (default `"value"`).
#' @inheritParams interp_points_to_raster
#' @return The output path, invisibly.
#' @examples
#' if (requireNamespace("gstat", quietly = TRUE)) {
#'   dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#'   gauges <- system.file("extdata", "gauges.gpkg", package = "rgeoproc")
#'   out <- tempfile(fileext = ".gpkg")
#'   interp_raster_to_points(dem, gauges, out, field = "elevation", method = "nearest")
#'   head(sf::st_read(out, quiet = TRUE))
#' }
#' @family interpolation
#' @export
interp_raster_to_points <- function(input,
                                    points,
                                    output,
                                    field = "value",
                                    method = "universal kriging",
                                    idp = 2,
                                    layer = NULL,
                                    overwrite = FALSE) {
  method <- .interp_method(method)
  r <- .as_rast(input)[[1]]
  p <- .match_crs(.read_vector(points, layer), r)
  cells <- sf::st_as_sf(terra::as.points(r, values = TRUE, na.rm = TRUE))
  names(cells)[1] <- "z"
  p[[field]] <- .interpolate(z ~ 1, cells, p, method, idp)
  .write_vector(p, output, overwrite)
}
