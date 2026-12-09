# Vector helpers built on sf (and exactextractr for zonal statistics).

#' Zonal statistics of a raster over polygons
#'
#' Summarises the raster cells covered by each polygon with
#' [exactextractr::exact_extract()], weighting partially covered cells by
#' their covered fraction, and writes the polygons with the result attached.
#'
#' @param polygons Polygon layer (path or `sf`).
#' @param input Path to the raster to summarise.
#' @param output Output vector path. Defaults to `<polygons>_zstats.<ext>`.
#' @param fun Summary operation of `exact_extract()`: `"min"`, `"max"`,
#'   `"count"`, `"sum"`, `"mean"` (default), `"median"`, `"quantile"`,
#'   `"mode"`, `"majority"`, `"minority"`, `"variety"`, `"variance"`,
#'   `"stdev"`, `"coefficient_of_variation"`, `"weighted_mean"`,
#'   `"weighted_sum"`, among others.
#' @param field Name of the result attribute (default `"Z"`). Ignored when
#'   `fun` returns several columns (e.g. several quantiles).
#' @param weights Weighting raster (path or `SpatRaster`) for
#'   `"weighted_mean"` and `"weighted_sum"`.
#' @param quantiles Quantiles for `fun = "quantile"`.
#' @param layer Layer name for `polygons`, if needed.
#' @param ncores Number of parallel processes (forked; 1 on Windows).
#' @inheritParams raster_compress
#' @return The polygons with the statistics attached (`sf`), invisibly. Also
#'   written to `output`.
#' @examples
#' if (requireNamespace("exactextractr", quietly = TRUE)) {
#'   districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
#'   dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#'   z <- vector_zonal_stats(districts, dem, tempfile(fileext = ".gpkg"), fun = "mean",
#'                           field = "mean_elev")
#'   sf::st_drop_geometry(z)
#' }
#' @family vector
#' @export
vector_zonal_stats <- function(polygons,
                               input,
                               output = NULL,
                               fun = "mean",
                               field = "Z",
                               weights = NULL,
                               quantiles = NULL,
                               layer = NULL,
                               ncores = 1,
                               overwrite = FALSE,
                               verbose = FALSE) {
  r <- .as_rast(input)
  if (is.null(output)) {
    if (!is.character(polygons)) stop("Provide 'output' when 'polygons' is not a file.", call. = FALSE)
    output <- .default_output(polygons, "_zstats")
  }
  .check_output(output, overwrite)
  .msg(verbose, "Reading polygons...")
  v <- .match_crs(.read_vector(polygons, layer), r, verbose)
  w <- if (is.null(weights)) NULL else .as_rast(weights)
  # Processing...
  .msg(verbose, "Computing zonal statistics...")
  res <- .zonal(r, v, fun, w, quantiles, ncores, verbose)
  if (is.data.frame(res)) v <- cbind(v, res) else v[[field]] <- res
  .write_vector(v, output, overwrite)
  invisible(v)
}

#' Repair invalid geometries
#'
#' Reports invalid geometries and repairs them with [sf::st_make_valid()].
#' Replaces the legacy `cleangeo`- and GRASS-based `fVectorFixGeometry()`.
#'
#' @param input Vector layer path.
#' @param output Output path. Defaults to `<input>_clean.<ext>`.
#' @param layer Layer name, if needed.
#' @inheritParams raster_compress
#' @return The output path, invisibly (`NULL` if nothing needed fixing and
#'   nothing was written).
#' @examples
#' bow <- sf::st_sf(id = 1, geometry = sf::st_sfc(sf::st_polygon(list(rbind(
#'   c(0, 0), c(1, 1), c(1, 0), c(0, 1), c(0, 0)))), crs = 3035))
#' f <- tempfile(fileext = ".gpkg")
#' sf::st_write(bow, f, quiet = TRUE)
#' out <- vector_fix_geometry(f, tempfile(fileext = ".gpkg"))
#' sf::st_is_valid(sf::st_read(out, quiet = TRUE))
#' @family vector
#' @export
vector_fix_geometry <- function(input,
                                output = NULL,
                                layer = NULL,
                                overwrite = FALSE,
                                verbose = TRUE) {
  v <- .read_vector(input, layer)
  if (is.null(output)) output <- .default_output(input, "_clean")
  valid <- sf::st_is_valid(v, reason = TRUE)
  bad <- valid != "Valid Geometry" & !is.na(valid)
  if (!any(bad)) {
    .msg(verbose, input, ": no invalid geometries, nothing written.")
    return(invisible(NULL))
  }
  if (verbose) {
    message(input, ": ", sum(bad), " invalid geometr", if (sum(bad) == 1) "y" else "ies", ":")
    tab <- table(sub("\\[.*", "", valid[bad]))
    for (k in names(tab)) message("  ", tab[[k]], " x ", k)
  }
  v <- sf::st_make_valid(v)
  .write_vector(v, output, overwrite)
}

#' Fill missing attribute values from neighbouring polygons
#'
#' Iteratively replaces `NA` values of `field` with a summary (`fun`) of the
#' values of the polygons that touch or overlap it. Polygons with the fewest missing
#' neighbours are filled first, and filled values are used in later
#' iterations. Polygons with no valued neighbour at all (e.g. islands) stay
#' `NA` and trigger a warning.
#'
#' @param input Polygon layer (path or `sf`).
#' @param field Name of the attribute to fill.
#' @param output Output vector path. Defaults to `<input>_filled.<ext>`.
#' @param fun Name of a summary function accepting `na.rm`, e.g. `"mean"`
#'   (default), `"median"`, `"min"`, `"max"`.
#' @param layer Layer name, if needed.
#' @param check_autocorrelation Logical. Print Moran's I of `field` (inverse
#'   squared distance between centroids, requires 'ape') before filling, to
#'   check that neighbours are informative?
#' @inheritParams raster_compress
#' @return The filled layer (`sf`), invisibly. Also written to `output`.
#' @examples
#' g <- sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 3, ymax = 3))), n = 3)
#' p <- sf::st_sf(v = c(1, 2, 3, 4, NA, 6, 7, 8, 9), geometry = g)
#' filled <- vector_fill_missing(p, "v", tempfile(fileext = ".gpkg"))
#' filled$v
#' @family vector
#' @export
vector_fill_missing <- function(input,
                                field,
                                output = NULL,
                                fun = "mean",
                                layer = NULL,
                                check_autocorrelation = FALSE,
                                overwrite = FALSE,
                                verbose = FALSE) {
  v <- .read_vector(input, layer)
  if (!field %in% names(v)) stop("Attribute '", field, "' not found.", call. = FALSE)
  if (is.null(output)) {
    if (!is.character(input)) stop("Provide 'output' when 'input' is not a file.", call. = FALSE)
    output <- .default_output(input, "_filled")
  }
  .check_output(output, overwrite)
  f <- match.fun(fun)
  x <- v[[field]]
  if (check_autocorrelation) {
    .need("ape", "Moran's I")
    ok <- !is.na(x)
    cen <- sf::st_centroid(sf::st_geometry(v)[ok])
    d <- unclass(sf::st_distance(cen))
    w <- 1 / d^2
    diag(w) <- 0
    message("Moran's I of '", field, "':")
    print(ape::Moran.I(x[ok], w))
  }
  # Processing...
  # Neighbours: every other polygon that intersects (touches or overlaps).
  nb <- Map(setdiff, sf::st_intersects(v), seq_len(nrow(v)))
  repeat {
    na_id <- which(is.na(x))
    if (length(na_id) == 0L) break
    n_na_nb <- vapply(na_id, function(i) sum(is.na(x[nb[[i]]])), numeric(1))
    before <- sum(is.na(x))
    for (i in na_id[order(n_na_nb)]) {
      vals <- x[nb[[i]]]
      if (any(!is.na(vals))) x[i] <- f(vals, na.rm = TRUE)
    }
    .msg(verbose, before - sum(is.na(x)), " values filled")
    if (sum(is.na(x)) == before) {
      warning(before, " polygon(s) have no valued neighbour and remain NA.", call. = FALSE)
      break
    }
  }
  v[[field]] <- x
  .write_vector(v, output, overwrite)
  invisible(v)
}

#' Create rings (outer buffers) around polygons
#'
#' For each polygon, returns the band between its boundary and its buffer at
#' distance `width`, i.e. `buffer(polygon, width) - polygon`. Attributes are
#' kept.
#'
#' @param input Polygon layer (path or `sf`).
#' @param width Ring width, in the units of the layer CRS.
#' @param output Output vector path. Defaults to `<input>_ring.<ext>`.
#' @param layer Layer name, if needed.
#' @param ncores Number of parallel processes (forked; 1 on Windows).
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
#' out <- vector_ring(districts, width = 200, tempfile(fileext = ".gpkg"))
#' sf::st_area(sf::st_read(out, quiet = TRUE))
#' @family vector
#' @export
vector_ring <- function(input,
                        width,
                        output = NULL,
                        layer = NULL,
                        ncores = 1,
                        overwrite = FALSE) {
  v <- .read_vector(input, layer)
  if (is.null(output)) {
    if (!is.character(input)) stop("Provide 'output' when 'input' is not a file.", call. = FALSE)
    output <- .default_output(input, "_ring")
  }
  if (isTRUE(sf::st_is_longlat(v))) warning("Layer is in geographic coordinates: 'width' is passed to sf::st_buffer() as is.", call. = FALSE)
  if (.Platform$OS.type == "windows") ncores <- 1
  g <- sf::st_geometry(v)
  chunks <- split(seq_along(g), ceiling(seq_along(g) / 1000))
  rings <- parallel::mclapply(chunks, function(ix) {
    gi <- g[ix]
    sf::st_sfc(mapply(function(a, b) sf::st_difference(a, b), sf::st_buffer(gi, width), gi,
                      SIMPLIFY = FALSE), crs = sf::st_crs(g))
  }, mc.cores = ncores)
  sf::st_geometry(v) <- do.call(c, rings)
  .write_vector(v, output, overwrite)
}

#' Reproject a vector layer
#'
#' Transforms a vector file to a new CRS with GDAL `ogr2ogr`, streaming
#' features rather than loading them. The output format follows the output
#' extension.
#'
#' @param input Vector layer path.
#' @param crs Target CRS, e.g. `"EPSG:3035"`.
#' @param output Output path. Defaults to `<input>_reprojected.<ext>`.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
#' out <- vector_reproject(districts, "EPSG:4326", tempfile(fileext = ".gpkg"))
#' sf::st_crs(sf::st_read(out, quiet = TRUE))$epsg
#' @family vector
#' @export
vector_reproject <- function(input,
                             crs,
                             output = NULL,
                             overwrite = FALSE,
                             verbose = FALSE) {
  .check_file(input)
  if (is.null(output)) output <- .default_output(input, "_reprojected")
  .check_output(output, overwrite)
  if (file.exists(output)) unlink(output)
  .gdal("vectortranslate", input, output, c("-t_srs", crs), verbose)
}

#' Line length or density per raster cell
#'
#' Rasterises a line layer (e.g. roads, rivers, power lines) as the total
#' line length within each cell, or as a density per km\eqn{^2}. The grid is
#' taken from `ref`, or built over the lines with resolution `res`.
#'
#' @param lines Line layer (path or `sf`).
#' @param output Output GeoTIFF path.
#' @param ref Optional reference raster defining the grid; lines are
#'   reprojected to its CRS.
#' @param res Cell size, in CRS units, when `ref` is `NULL`. The layer must
#'   then be in a projected CRS.
#' @param density Logical. Return length per km\eqn{^2} (in `unit` per
#'   km\eqn{^2}) instead of length per cell?
#' @param unit Length unit: `"m"` (default) or `"km"`.
#' @param layer Layer name for `lines`, if needed.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' roads <- system.file("extdata", "roads.gpkg", package = "rgeoproc")
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' vector_line_density(roads, out, ref = dem, density = TRUE, unit = "km")
#' terra::global(terra::rast(out), "max", na.rm = TRUE)
#' @family vector
#' @export
vector_line_density <- function(lines,
                                output,
                                ref = NULL,
                                res = NULL,
                                density = FALSE,
                                unit = c("m", "km"),
                                layer = NULL,
                                gdal_options = gdal_co(predictor = 3),
                                overwrite = FALSE) {
  unit <- match.arg(unit)
  .check_output(output, overwrite)
  v <- .read_vector(lines, layer)
  if (!all(sf::st_geometry_type(v) %in% c("LINESTRING", "MULTILINESTRING"))) {
    stop("'lines' must be a LINESTRING or MULTILINESTRING layer.", call. = FALSE)
  }
  if (!is.null(ref)) {
    tmpl <- terra::rast(.as_rast(ref))
    v <- .match_crs(v, tmpl)
  } else {
    if (is.null(res)) stop("Provide either 'ref' or 'res'.", call. = FALSE)
    if (isTRUE(sf::st_is_longlat(v))) stop("Use a projected CRS when building the grid from 'res'.", call. = FALSE)
    vv <- terra::vect(v)
    # Pad by half a cell so that horizontal or vertical lines still span a grid.
    tmpl <- terra::rast(terra::extend(terra::ext(vv), res / 2), resolution = res, crs = terra::crs(vv))
  }
  # Processing...
  out <- terra::rasterizeGeom(terra::vect(v), tmpl, fun = "length", unit = unit)
  if (density) out <- out / terra::cellSize(tmpl, unit = "km")
  names(out) <- if (density) paste0("length_", unit, "_per_km2") else paste0("length_", unit)
  .write_rast(out, output, gdal_options, datatype = "FLT4S", overwrite = overwrite)
}
