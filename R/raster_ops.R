# Raster operations built on terra (block-wise, out-of-memory) and GDAL.

#' Clip a raster to a polygon layer
#'
#' Cuts a raster to the bounding box of a polygon layer and, optionally, masks
#' the cells outside the polygons. The output stays on the input grid: the
#' clipping window is snapped outwards to whole input cells, so no resampling
#' takes place.
#'
#' @param input Path to the input raster.
#' @param polygons Path to a polygon vector file (any OGR format), or an `sf`
#'   object. Reprojected to the raster CRS if needed.
#' @param output Output path. Defaults to `<input>_clip.tif`.
#' @param crop_to_cutline Logical. `FALSE` (default, faster) keeps every cell
#'   in the bounding box of `polygons`; `TRUE` also sets cells outside the
#'   polygons to NoData. Cells touched by a polygon boundary are kept.
#' @param layer Layer name, for multi-layer sources such as GeoPackages.
#' @param nodata NoData value for masked cells. Defaults to the input NoData
#'   value, or a type-appropriate value (`NaN` for floating point).
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_clip(dem, districts, out, crop_to_cutline = TRUE)
#' terra::rast(out)
#' @family raster
#' @export
raster_clip <- function(input,
                        polygons,
                        output = NULL,
                        crop_to_cutline = FALSE,
                        layer = NULL,
                        nodata = NULL,
                        gdal_options = gdal_co(),
                        overwrite = FALSE,
                        verbose = FALSE) {
  r <- .as_rast(input)
  if (is.null(output)) output <- .default_output(input, "_clip", "tif")
  .check_output(output, overwrite)
  # Reading...
  v <- .match_crs(.read_vector(polygons, layer), r, verbose)
  e <- terra::align(terra::ext(terra::vect(v)), r, snap = "out")
  e <- terra::intersect(e, terra::ext(r))
  if (is.null(e)) stop("polygons do not overlap the raster.", call. = FALSE)
  ev <- as.vector(e)
  # Processing...
  if (!crop_to_cutline) {
    .gdal("translate", input, output,
          c("-projwin", .num(ev[c("xmin", "ymax", "xmax", "ymin")]), "-of", "GTiff",
            .co_args(gdal_options)), verbose)
  } else {
    cut <- tempfile(fileext = ".gpkg")
    on.exit(unlink(cut), add = TRUE)
    sf::write_sf(sf::st_geometry(v), cut, quiet = TRUE)
    if (is.null(nodata)) nodata <- .nodata(input)
    if (is.null(nodata)) nodata <- .nodata_for_type(.datatype(input))
    .gdal("warp", input, output,
          c("-cutline", cut, "-te", .num(ev[c("xmin", "ymin", "xmax", "ymax")]),
            "-tr", .num(terra::res(r)), "-r", "near", "-dstnodata", nodata,
            "-wo", "CUTLINE_ALL_TOUCHED=TRUE", "-multi", "-wo", paste0("NUM_THREADS=", .threads()),
            "-overwrite", .co_args(gdal_options)), verbose)
  }
  invisible(output)
}

#' Set cells of a given value to NoData
#'
#' Cells equal to `value` become NoData, and `value` is declared as the NoData
#' flag of the output. Cells that were already NoData stay NoData.
#'
#' @param input Path to the input raster.
#' @param output Output path. Defaults to `<input>_null.tif`.
#' @param value Numeric value to turn into NoData (default 0).
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' r <- terra::rast(dem) > 110
#' f <- tempfile(fileext = ".tif")
#' terra::writeRaster(r, f, datatype = "INT1U")
#' out <- tempfile(fileext = ".tif")
#' raster_value_to_nodata(f, out, value = 0)
#' terra::freq(terra::rast(out))
#' @family raster
#' @export
raster_value_to_nodata <- function(input,
                                   output = NULL,
                                   value = 0,
                                   gdal_options = gdal_co(),
                                   overwrite = FALSE) {
  r <- .as_rast(input)
  if (is.null(output)) output <- .default_output(input, "_null", "tif")
  .check_output(output, overwrite)
  out <- terra::classify(r, cbind(value, NA))
  .write_rast(out, output, gdal_options, datatype = terra::datatype(r)[1],
              NAflag = value, overwrite = overwrite)
}

#' Replace NoData cells by a value
#'
#' Every NoData cell is replaced by `value`, so the output has no missing
#' cells.
#'
#' @inheritParams raster_value_to_nodata
#' @param output Output path. Defaults to `<input>_nonull.tif`.
#' @param value Numeric value written in place of NoData (default 0).
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_nodata_to_value(dem, out, value = -1)
#' sum(is.na(terra::values(terra::rast(out))))
#' @family raster
#' @export
raster_nodata_to_value <- function(input,
                                   output = NULL,
                                   value = 0,
                                   gdal_options = gdal_co(),
                                   overwrite = FALSE) {
  r <- .as_rast(input)
  if (is.null(output)) output <- .default_output(input, "_nonull", "tif")
  .check_output(output, overwrite)
  out <- terra::subst(r, NA, value)
  .write_rast(out, output, gdal_options, datatype = terra::datatype(r)[1], overwrite = overwrite)
}

#' Create a binary data mask from a raster
#'
#' Writes a Byte raster that is 1 where the first band of `input` has data and
#' 0 elsewhere, optionally also as polygons.
#'
#' @param input Path to the input raster.
#' @param output Output GeoTIFF path. Defaults to `<input>_mask.tif`.
#' @param as_polygon Logical. Also write the data area as polygons to a
#'   GeoPackage next to `output`?
#' @param null_as_zero Logical. If `FALSE` (default) the 0 cells are flagged
#'   as NoData; if `TRUE` they are kept as valid zeros.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_mask_binary(dem, out)
#' terra::freq(terra::rast(out))
#' @family raster
#' @export
raster_mask_binary <- function(input,
                               output = NULL,
                               as_polygon = FALSE,
                               null_as_zero = FALSE,
                               gdal_options = gdal_co(predictor = 2),
                               overwrite = FALSE) {
  r <- .as_rast(input)[[1]]
  if (is.null(output)) output <- .default_output(input, "_mask", "tif")
  .check_output(output, overwrite)
  m <- terra::ifel(is.na(r), 0L, 1L)
  .write_rast(m, output, gdal_options, datatype = "INT1U",
              NAflag = if (null_as_zero) NULL else 0, overwrite = overwrite)
  if (as_polygon) {
    raster_polygonize(output, .default_output(output, "", "gpkg"), field = "mask",
                      overwrite = overwrite)
  }
  invisible(output)
}

#' Polygonise a raster
#'
#' Converts connected groups of cells with the same value into polygons (one
#' feature per connected region, as `gdal_polygonize`). NoData cells are
#' skipped.
#'
#' @param input Path to the input raster (first band is used).
#' @param output Output vector path; the format follows the extension
#'   (e.g. `.gpkg`, `.shp`).
#' @param field Name of the attribute holding the cell value (default `"DN"`).
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' classes <- tempfile(fileext = ".tif")
#' raster_reclassify(dem, classes, cbind(c(0, 105, 115), c(105, 115, 200), 1:3), datatype = "INT1U")
#' out <- tempfile(fileext = ".gpkg")
#' raster_polygonize(classes, out, field = "class")
#' sf::st_read(out, quiet = TRUE)
#' @family raster
#' @export
raster_polygonize <- function(input,
                              output,
                              field = "DN",
                              overwrite = FALSE) {
  r <- .as_rast(input)[[1]]
  p <- terra::disagg(terra::as.polygons(r, aggregate = TRUE, values = TRUE, na.rm = TRUE))
  names(p) <- field
  .write_vector(sf::st_as_sf(p), output, overwrite)
}

#' Conditional raster calculator
#'
#' Applies `A <operator> value` (or replaces by `value`) to the cells of `A`
#' that satisfy `A <condition> threshold`, optionally only inside polygons.
#' Cells that fail the condition, or lie outside `polygons`, keep their value.
#'
#' @param input Path to the input raster `A`.
#' @param output Output path. Defaults to `<input>_calc.tif`.
#' @param operator One of `"+"`, `"-"`, `"*"`, `"/"`, or `NULL` to replace the
#'   selected cells by `value`.
#' @param value A number, or the path to a raster `B` on the same grid as `A`
#'   (see [raster_align()]).
#' @param condition One of `"<"`, `"<="`, `">"`, `">="`, or `NULL` to update
#'   every cell.
#' @param threshold Numeric threshold used by `condition`.
#' @param polygons Optional polygon layer (path or `sf`) limiting the update.
#'   Cells touched by the polygons are included.
#' @param layer Layer name for `polygons`, if needed.
#' @param update_nodata Logical. Treat NoData cells of `A` as 0 (or as 1 when
#'   `operator` is `"*"` or `"/"`) so they are updated too?
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' \dontrun{
#' # Double every cell below 0.5 inside a study area
#' raster_calc("in.tif", "out.tif", operator = "*", value = 2,
#'             condition = "<", threshold = 0.5, polygons = "aoi.gpkg")
#' }
#' @family raster
#' @export
raster_calc <- function(input,
                        output = NULL,
                        operator = NULL,
                        value = 0,
                        condition = NULL,
                        threshold = 0,
                        polygons = NULL,
                        layer = NULL,
                        update_nodata = FALSE,
                        gdal_options = gdal_co(predictor = 3),
                        overwrite = FALSE) {
  if (!is.null(operator)) operator <- match.arg(operator, c("+", "-", "*", "/"))
  if (!is.null(condition)) condition <- match.arg(condition, c("<", "<=", ">", ">="))
  A0 <- .as_rast(input)
  if (is.null(output)) output <- .default_output(input, "_calc", "tif")
  .check_output(output, overwrite)
  # Processing...
  A <- A0
  if (update_nodata) A <- terra::subst(A, NA, if (!is.null(operator) && operator %in% c("*", "/")) 1 else 0)
  if (is.numeric(value)) {
    B <- value
  } else {
    B <- .as_rast(value)
    if (!terra::compareGeom(A, B, stopOnError = FALSE)) {
      stop("'value' raster is not on the grid of 'input'; use raster_align() first.", call. = FALSE)
    }
  }
  new <- if (is.null(operator)) A * 0 + B else switch(operator,
    "+" = A + B, "-" = A - B, "*" = A * B, "/" = A / B)
  res <- if (is.null(condition)) new else {
    cond <- switch(condition, "<" = A < threshold, "<=" = A <= threshold,
                   ">" = A > threshold, ">=" = A >= threshold)
    terra::ifel(cond, new, A)
  }
  if (!is.null(polygons)) {
    v <- .match_crs(.read_vector(polygons, layer), A0)
    inside <- terra::rasterize(terra::vect(v), A0, field = 1, touches = TRUE)
    res <- terra::ifel(is.na(inside), A0, res)
  }
  .write_rast(res, output, gdal_options, datatype = "FLT4S", overwrite = overwrite)
}

#' Overlay rasters, filling gaps in order of priority
#'
#' Combines several rasters into one: each cell takes the value of the first
#' raster in `inputs` that has data there, so earlier rasters overlay later
#' ones (as GRASS `r.patch`). The output covers the union of the input extents
#' on the grid of the first raster.
#'
#' @param inputs Character vector of raster paths, highest priority first.
#' @param output Output GeoTIFF path.
#' @param align Logical. Resample rasters that are not on the grid of the first
#'   one? If `FALSE` (default) such inputs raise an error.
#' @param method Resampling method used when `align = TRUE`.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' top <- tempfile(fileext = ".tif")
#' raster_value_to_nodata(dem, top, value = 0)
#' filled <- tempfile(fileext = ".tif")
#' raster_nodata_to_value(dem, filled, value = 0)
#' out <- tempfile(fileext = ".tif")
#' raster_overlay(c(top, filled), out)
#' sum(is.na(terra::values(terra::rast(out))))
#' @family raster
#' @export
raster_overlay <- function(inputs,
                           output,
                           align = FALSE,
                           method = "bilinear",
                           gdal_options = gdal_co(),
                           overwrite = FALSE) {
  if (length(inputs) < 2L) stop("At least two rasters are needed.", call. = FALSE)
  .check_output(output, overwrite)
  rs <- lapply(inputs, .as_rast)
  r1 <- rs[[1]]
  for (i in seq_along(rs)[-1]) {
    same <- terra::same.crs(r1, rs[[i]]) &&
      isTRUE(all.equal(terra::res(r1), terra::res(rs[[i]]))) &&
      isTRUE(all.equal(terra::origin(r1), terra::origin(rs[[i]])))
    if (!same) {
      if (!align) stop("'", inputs[i], "' is not on the grid of '", inputs[1],
                       "'. Use align = TRUE.", call. = FALSE)
      ext_i <- terra::ext(terra::project(terra::as.polygons(terra::ext(rs[[i]]), crs = terra::crs(rs[[i]])),
                                        terra::crs(r1)))
      tmpl <- terra::extend(terra::rast(r1), terra::align(ext_i, r1, snap = "out"))
      tmpl <- terra::crop(tmpl, terra::align(ext_i, r1, snap = "out"))
      rs[[i]] <- terra::project(rs[[i]], tmpl, method = method)
    }
  }
  out <- terra::merge(terra::sprc(rs), first = TRUE)
  .write_rast(out, output, gdal_options, overwrite = overwrite)
}

#' Reclassify raster values
#'
#' Maps ranges or single values to new values with [terra::classify()].
#'
#' @param input Path to the input raster.
#' @param output Output GeoTIFF path.
#' @param rcl Reclassification table: a matrix or the path to a header-less
#'   CSV file. Three columns mean `from, to, becomes` (ranges); two columns
#'   mean `is, becomes` (exact values, useful for integer classes).
#' @param include_lowest Logical. Include the lowest `from` value in the first
#'   interval (or the highest `to` value when `right = FALSE`)?
#' @param right Logical. Intervals closed on the right (and open on the left)?
#'   `NA` leaves both ends open.
#' @param datatype Output data type (default `"FLT4S"`).
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' rcl <- cbind(c(0, 105, 115), c(105, 115, 200), c(1, 2, 3))
#' raster_reclassify(dem, out, rcl, datatype = "INT1U")
#' terra::freq(terra::rast(out))
#' @family raster
#' @export
raster_reclassify <- function(input,
                              output,
                              rcl,
                              include_lowest = FALSE,
                              right = TRUE,
                              datatype = "FLT4S",
                              gdal_options = gdal_co(),
                              overwrite = FALSE) {
  r <- .as_rast(input)
  .check_output(output, overwrite)
  if (is.character(rcl)) rcl <- as.matrix(utils::read.csv(.check_file(rcl), header = FALSE))
  if (!ncol(rcl) %in% c(2L, 3L)) stop("'rcl' must have 2 or 3 columns.", call. = FALSE)
  out <- terra::classify(r, rcl, include.lowest = include_lowest, right = right)
  .write_rast(out, output, gdal_options, datatype = datatype, overwrite = overwrite)
}

#' Rasterise a vector layer on the grid of a reference raster
#'
#' Burns a constant or an attribute of a vector layer into a new raster with
#' the CRS, extent and resolution of `ref`. Cells not covered keep NoData.
#' Replaces both `fRasterize()` and `fFasterize()`.
#'
#' @param polygons Vector layer (path or `sf`); points and lines also work.
#' @param ref Path to the reference raster defining the output grid.
#' @param output Output GeoTIFF path.
#' @param burn A number burnt into every covered cell, or the name of a
#'   numeric attribute of `polygons`.
#' @param layer Layer name for `polygons`, if needed.
#' @param touches Logical. Burn every cell touched by a polygon (`TRUE`) or only
#'   cells whose centre is inside (`FALSE`, default)?
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' districts <- system.file("extdata", "districts.gpkg", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_rasterize(districts, dem, out, burn = "population")
#' terra::freq(terra::rast(out))
#' @family raster
#' @export
raster_rasterize <- function(polygons,
                             ref,
                             output,
                             burn = 1,
                             layer = NULL,
                             touches = FALSE,
                             gdal_options = gdal_co(),
                             overwrite = FALSE,
                             verbose = FALSE) {
  r <- .as_rast(ref)
  .check_output(output, overwrite)
  v <- .match_crs(.read_vector(polygons, layer), r, verbose)
  if (is.character(burn) && !burn %in% names(v)) {
    stop("Attribute '", burn, "' not found in polygons.", call. = FALSE)
  }
  terra::rasterize(terra::vect(v), terra::rast(r), field = burn, touches = touches,
                   filename = output, overwrite = overwrite, wopt = list(gdal = gdal_options))
  invisible(output)
}

#' Fill NoData gaps by neighbourhood interpolation
#'
#' Fills NoData cells from valid cells within a circular window, growing the
#' filled area in steps of `step` cells until `distance` cells are reached.
#' Valid cells are never modified. This is a terra re-implementation of the
#' GRASS `r.fill.stats` approach used by the legacy `fRasterFillNulls()`, so
#' GRASS is no longer needed; values can differ slightly from `r.fill.stats`.
#'
#' @param input Path to the input raster.
#' @param output Output GeoTIFF path. Defaults to `<input>_filled.tif`.
#' @param method `"wmean"` (inverse-distance-squared weighted mean, default;
#'   `"idw"` is a synonym), `"mean"`, `"median"` or `"mode"` (the last two
#'   suit categorical data).
#' @param distance Maximum fill distance, in cells.
#' @param step Window radius, in cells, of each fill iteration.
#' @param polygons Optional polygon layer (path or `sf`): only gaps inside are
#'   filled.
#' @param layer Layer name for `polygons`, if needed.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_fill_gaps(dem, out, method = "wmean", distance = 2, step = 1)
#' c(before = sum(is.na(terra::values(terra::rast(dem)))),
#'   after = sum(is.na(terra::values(terra::rast(out)))))
#' @family raster
#' @export
raster_fill_gaps <- function(input,
                             output = NULL,
                             method = "wmean",
                             distance = 3,
                             step = 3,
                             polygons = NULL,
                             layer = NULL,
                             gdal_options = gdal_co(predictor = 3),
                             overwrite = FALSE,
                             verbose = FALSE) {
  if (identical(method, "idw")) method <- "wmean"
  method <- match.arg(method, c("wmean", "mean", "median", "mode"))
  stopifnot(distance >= 1, step >= 1)
  if (step > distance) step <- distance
  r0 <- .as_rast(input)
  if (is.null(output)) output <- .default_output(input, "_filled", "tif")
  .check_output(output, overwrite)
  radii <- rep(step, floor(distance / step))
  if (sum(radii) < distance) radii <- c(radii, distance - sum(radii))
  # Processing...
  r <- r0
  for (i in seq_along(radii)) {
    .msg(verbose, "Fill step ", i, "/", length(radii), " (radius ", radii[i], " cells)")
    k <- radii[i]
    d <- sqrt(outer((-k:k)^2, (-k:k)^2, "+"))
    if (method %in% c("wmean", "mean")) {
      w <- if (method == "wmean") 1 / d^2 else d * 0 + 1
      w[d > k | d == 0] <- 0
      num <- terra::focal(r, w, fun = "sum", na.rm = TRUE)
      den <- terra::focal(!is.na(r), w, fun = "sum", na.rm = TRUE)
      r <- terra::ifel(is.na(r) & den > 0, num / den, r)
    } else {
      w <- d * 0 + 1
      w[d > k] <- NA
      r <- terra::focal(r, w, fun = if (method == "mode") "modal" else "median",
                        na.rm = TRUE, na.policy = "only")
    }
    r <- terra::writeRaster(r, tempfile(fileext = ".tif"))
  }
  if (!is.null(polygons)) {
    v <- .match_crs(.read_vector(polygons, layer), r0)
    inside <- terra::rasterize(terra::vect(v), r0, field = 1, touches = TRUE)
    r <- terra::ifel(is.na(inside), r0, r)
  }
  .write_rast(r, output, gdal_options, overwrite = overwrite)
}

#' Split a raster into tiles
#'
#' Cuts a raster into `nx` by `ny` tiles of (nearly) equal size, written as
#' `<input>_<xoff>.<yoff>.<xsize>.<ysize>_tile.tif` in `out_dir`.
#'
#' @param input Path to the input raster.
#' @param nx,ny Number of tiles along x (columns) and y (rows).
#' @param out_dir Output directory (default: the input's directory).
#' @param grid Logical. Also write a GeoPackage `<input>_tiles.gpkg` with the
#'   tile footprints and their `id`?
#' @param ncores Number of parallel processes (forked; 1 on Windows).
#' @inheritParams raster_compress
#' @return The tile paths, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' tiles <- raster_tiles(dem, nx = 2, ny = 2, out_dir = tempfile(), grid = TRUE)
#' basename(tiles)
#' @family raster
#' @export
raster_tiles <- function(input,
                         nx = 2,
                         ny = 2,
                         out_dir = dirname(input),
                         grid = FALSE,
                         ncores = 1,
                         gdal_options = gdal_co(),
                         overwrite = FALSE) {
  r <- .as_rast(input)
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  cuts <- function(n, k) {
    b <- unique(round(seq(0, n, length.out = min(k, n) + 1)))
    cbind(off = utils::head(b, -1), size = diff(b))
  }
  cx <- cuts(terra::ncol(r), nx)
  cy <- cuts(terra::nrow(r), ny)
  win <- cbind(cx[rep(seq_len(nrow(cx)), times = nrow(cy)), , drop = FALSE],
               cy[rep(seq_len(nrow(cy)), each = nrow(cx)), , drop = FALSE])
  win <- win[, c(1, 3, 2, 4), drop = FALSE]
  ids <- apply(win, 1, paste, collapse = ".")
  stem <- file.path(out_dir, basename(tools::file_path_sans_ext(input)))
  paths <- paste0(stem, "_", ids, "_tile.tif")
  if (!overwrite && any(file.exists(paths))) stop("Tiles exist; use overwrite = TRUE.", call. = FALSE)
  if (.Platform$OS.type == "windows") ncores <- 1
  # Writing...
  parallel::mclapply(seq_along(paths), function(i) {
    .gdal("translate", input, paths[i],
          c("-srcwin", win[i, ], "-of", "GTiff", .co_args(gdal_options)))
  }, mc.cores = ncores)
  if (grid) {
    polys <- lapply(paths, function(p) sf::st_as_sfc(sf::st_bbox(terra::rast(p))))
    g <- sf::st_sf(id = ids, geometry = do.call(c, polys))
    .write_vector(g, paste0(stem, "_tiles.gpkg"), overwrite = TRUE)
  }
  invisible(paths)
}

#' Extract raster cell centres as points
#'
#' @param input Path to a raster or NetCDF file (first layer is used).
#' @param output Output vector path. Defaults to `<input>_centroids.gpkg`.
#' @param values Logical. Keep cell values as an attribute and drop NoData
#'   cells?
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".gpkg")
#' raster_centroids(dem, out, values = TRUE)
#' nrow(sf::st_read(out, quiet = TRUE))
#' @family raster
#' @export
raster_centroids <- function(input,
                             output = NULL,
                             values = FALSE,
                             overwrite = FALSE) {
  r <- .as_rast(input)[[1]]
  if (is.null(output)) output <- .default_output(input, "_centroids", "gpkg")
  p <- terra::as.points(r, values = values, na.rm = values)
  .write_vector(sf::st_as_sf(p), output, overwrite)
}

#' Extract the raster grid as polygons
#'
#' @param input Path to a raster or NetCDF file (first layer is used).
#' @param output Output vector path. Defaults to `<input>_grid.gpkg`.
#' @param values Logical. Include cell values as attributes?
#' @param dissolve Logical. Merge adjacent cells with the same value?
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".gpkg")
#' raster_grid(dem, out)
#' nrow(sf::st_read(out, quiet = TRUE))
#' @family raster
#' @export
raster_grid <- function(input,
                        output = NULL,
                        values = FALSE,
                        dissolve = FALSE,
                        overwrite = FALSE) {
  r <- .as_rast(input)[[1]]
  if (is.null(output)) output <- .default_output(input, "_grid", "gpkg")
  p <- terra::as.polygons(r, aggregate = dissolve, values = values, na.rm = FALSE)
  .write_vector(sf::st_as_sf(p), output, overwrite)
}
