# Raster operations delegated to GDAL (through sf::gdal_utils) so that files
# larger than memory are streamed rather than loaded.

#' Compress a raster file
#'
#' Rewrites a raster as a compressed GeoTIFF (DEFLATE by default) to save disk
#' space. Values, grid and CRS are unchanged.
#'
#' @param input Path to the input raster.
#' @param output Path to the output GeoTIFF. Defaults to `<input>_compressed.tif`.
#' @param gdal_options GDAL creation options, see [gdal_co()].
#' @param overwrite Logical. Replace `output` if it exists?
#' @param verbose Logical. Print GDAL progress?
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_compress(dem, out)
#' terra::rast(out)
#' @family raster
#' @export
raster_compress <- function(input,
                            output = NULL,
                            gdal_options = gdal_co(),
                            overwrite = FALSE,
                            verbose = FALSE) {
  .check_file(input)
  if (is.null(output)) output <- .default_output(input, "_compressed", "tif")
  .check_output(output, overwrite)
  .gdal("translate", input, output, c("-of", "GTiff", .co_args(gdal_options)), verbose)
}

#' Assign a CRS to a raster without reprojecting it
#'
#' Overwrites the CRS metadata of a raster in place. Cell values and the grid
#' are untouched: use this to fix a missing or wrong CRS, and
#' [raster_reproject()] to transform the data.
#'
#' If the GDAL command-line tool `gdal_edit.py` (or `gdal_edit`) is available
#' the header is edited in place, otherwise the file is rewritten.
#'
#' @param input Path to the raster to edit (modified in place).
#' @param crs Target CRS, any form GDAL accepts (e.g. `"EPSG:3857"`).
#' @param verbose Logical. Print progress?
#' @return The input path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' f <- tempfile(fileext = ".tif")
#' file.copy(dem, f)
#' raster_assign_crs(f, "EPSG:3035")
#' terra::crs(terra::rast(f), describe = TRUE)$code
#' @family raster
#' @export
raster_assign_crs <- function(input,
                              crs,
                              verbose = FALSE) {
  .check_file(input)
  tool <- Sys.which(c("gdal_edit.py", "gdal_edit"))
  tool <- tool[nzchar(tool)]
  if (length(tool) > 0L) {
    status <- system2(tool[1], c("-a_srs", shQuote(crs), shQuote(input)),
                      stdout = if (verbose) "" else FALSE)
    if (status != 0L) stop("gdal_edit failed on '", input, "'.", call. = FALSE)
  } else {
    tmp <- tempfile(fileext = ".tif")
    .gdal("translate", input, tmp, c("-a_srs", crs, .co_args(gdal_co())), verbose)
    file.copy(tmp, input, overwrite = TRUE)
    unlink(tmp)
  }
  invisible(input)
}

#' Reproject a raster
#'
#' Warps a raster to a new CRS with `gdalwarp`.
#'
#' @inheritParams raster_compress
#' @param crs Target CRS, e.g. `"EPSG:3857"`.
#' @param output Output path. Defaults to `<input>_<crs>.tif`.
#' @param method Resampling method, one of `"near"`, `"bilinear"`, `"cubic"`,
#'   `"cubicspline"`, `"lanczos"`, `"average"`, `"rms"`, `"mode"`, `"max"`,
#'   `"min"`, `"med"`, `"q1"`, `"q3"`, `"sum"`.
#' @param normalised_sum Logical. Rescale the output so that the sum of its
#'   cells equals the sum of the input cells (for count-like quantities such as
#'   population).
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_reproject(dem, "EPSG:4326", out, method = "bilinear")
#' terra::rast(out)
#' @family raster
#' @export
raster_reproject <- function(input,
                             crs,
                             output = NULL,
                             method = "near",
                             normalised_sum = FALSE,
                             gdal_options = gdal_co(),
                             overwrite = FALSE,
                             verbose = FALSE) {
  .check_file(input)
  .check_method(method)
  if (is.null(output)) output <- .default_output(input, paste0("_", gsub("[^A-Za-z0-9]", "", crs)), "tif")
  .check_output(output, overwrite)
  tmp <- if (normalised_sum) tempfile(fileext = ".tif") else output
  .gdal("warp", input, tmp,
        c("-t_srs", crs, "-r", method, "-multi", "-wo", paste0("NUM_THREADS=", .threads()),
          "-overwrite", .co_args(gdal_options)), verbose)
  if (normalised_sum) .normalise_sum(input, tmp, output, gdal_options, overwrite)
  invisible(output)
}

# Rescale `tmp` so that its global sum equals that of `reference`, write to output.
.normalise_sum <- function(reference,
                           tmp,
                           output,
                           gdal_options,
                           overwrite) {
  s_in <- terra::global(terra::rast(reference), "sum", na.rm = TRUE)$sum
  r_out <- terra::rast(tmp)
  s_out <- terra::global(r_out, "sum", na.rm = TRUE)$sum
  if (!is.finite(s_out) || s_out == 0) {
    warning("Output sums to zero; normalised_sum skipped.", call. = FALSE)
    file.copy(tmp, output, overwrite = TRUE)
  } else {
    .write_rast(r_out * (s_in / s_out), output, gdal_options, overwrite = TRUE)
  }
  unlink(tmp)
}

#' Align a raster to the grid of a reference raster
#'
#' Reprojects and resamples `input` so that it has exactly the CRS, extent and
#' resolution of `ref`, so the two can be combined cell by cell.
#'
#' Unlike the legacy `fRasterCompatible()`, the input is never overwritten by
#' default. If `input` already matches `ref` it is copied to `output` unchanged.
#'
#' @inheritParams raster_reproject
#' @param ref Path to the reference raster.
#' @param output Output path. Defaults to `<input>_aligned.tif`.
#' @param method Resampling method (default `"bilinear"`), see [raster_reproject()].
#' @param nodata Output NoData value. Defaults to the NoData value of `ref`,
#'   then of `input`.
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' coarse <- tempfile(fileext = ".tif")
#' raster_rescale(dem, 4, coarse, method = "average")
#' out <- tempfile(fileext = ".tif")
#' raster_align(coarse, ref = dem, output = out)
#' terra::compareGeom(terra::rast(out), terra::rast(dem))
#' @family raster
#' @export
raster_align <- function(input,
                         ref,
                         output = NULL,
                         method = "bilinear",
                         nodata = NULL,
                         normalised_sum = FALSE,
                         gdal_options = gdal_co(),
                         overwrite = FALSE,
                         verbose = FALSE) {
  .check_file(input)
  .check_file(ref)
  .check_method(method)
  if (is.null(output)) output <- .default_output(input, "_aligned", "tif")
  .check_output(output, overwrite)
  r_ref <- terra::rast(ref)
  r_in <- terra::rast(input)
  if (terra::compareGeom(r_ref, r_in, stopOnError = FALSE)) {
    .msg(verbose, "input already matches ref; copying.")
    .gdal("translate", input, output, c("-of", "GTiff", .co_args(gdal_options)), verbose)
    return(invisible(output))
  }
  if (is.null(nodata)) nodata <- .nodata(ref)
  if (is.null(nodata)) nodata <- .nodata(input)
  e <- as.vector(terra::ext(r_ref))
  opts <- c("-t_srs", terra::crs(r_ref), "-tr", .num(terra::res(r_ref)),
            "-te", .num(e[c("xmin", "ymin", "xmax", "ymax")]), "-r", method,
            if (!is.null(nodata)) c("-dstnodata", nodata),
            "-multi", "-wo", paste0("NUM_THREADS=", .threads()), "-overwrite", .co_args(gdal_options))
  tmp <- if (normalised_sum) tempfile(fileext = ".tif") else output
  .gdal("warp", input, tmp, opts, verbose)
  if (normalised_sum) .normalise_sum(input, tmp, output, gdal_options, overwrite)
  invisible(output)
}

#' Resample a raster by a scale factor
#'
#' Multiplies the cell size of a raster by `scale` (e.g. `scale = 2` doubles
#' the cell size, halving the number of rows and columns) while keeping its
#' extent and CRS.
#'
#' @inheritParams raster_reproject
#' @param scale Positive numeric scale factor applied to the cell size. A
#'   length-2 vector scales x and y separately.
#' @param output Output path. Defaults to `<input>_x<scale>.tif`.
#' @param method Resampling method (default `"bilinear"`). Use `"average"`,
#'   `"mode"` or `"sum"` when aggregating to coarser cells.
#' @param normalised_sum Logical. Rescale the output so that the sum of its
#'   cells equals the sum of the input cells (for count-like quantities).
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".tif")
#' raster_rescale(dem, 2, out, method = "average")
#' dim(terra::rast(out))
#' @family raster
#' @export
raster_rescale <- function(input,
                           scale,
                           output = NULL,
                           method = "bilinear",
                           normalised_sum = FALSE,
                           gdal_options = gdal_co(),
                           overwrite = FALSE,
                           verbose = FALSE) {
  .check_file(input)
  .check_method(method)
  stopifnot(is.numeric(scale), all(scale > 0))
  if (is.null(output)) output <- .default_output(input, paste0("_x", scale[1]), "tif")
  .check_output(output, overwrite)
  r <- terra::rast(input)
  e <- as.vector(terra::ext(r))
  nodata <- .nodata(input)
  tmp <- if (normalised_sum) tempfile(fileext = ".tif") else output
  .gdal("warp", input, tmp,
        c("-tr", .num(terra::res(r) * rep_len(scale, 2)), "-te", .num(e[c("xmin", "ymin", "xmax", "ymax")]),
          "-r", method, if (!is.null(nodata)) c("-dstnodata", nodata),
          "-multi", "-wo", paste0("NUM_THREADS=", .threads()), "-overwrite", .co_args(gdal_options)),
        verbose)
  if (normalised_sum) .normalise_sum(input, tmp, output, gdal_options, overwrite)
  invisible(output)
}

#' Mosaic several rasters into one file
#'
#' Builds a virtual mosaic of `inputs` and writes it as a single GeoTIFF.
#' Where inputs overlap, the last one listed wins (GDAL `gdalbuildvrt`
#' behaviour); use [raster_overlay()] to control priority and fill gaps.
#'
#' @param inputs Character vector of raster paths with the same CRS and band
#'   structure, e.g. `list.files(pattern = "\\.tif$", full.names = TRUE)`.
#' @param output Output GeoTIFF path.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' d <- tempfile()
#' tiles <- raster_tiles(dem, 2, 1, out_dir = d)
#' out <- tempfile(fileext = ".tif")
#' raster_mosaic(tiles, out)
#' dim(terra::rast(out))
#' @family raster
#' @export
raster_mosaic <- function(inputs,
                          output,
                          gdal_options = gdal_co(),
                          overwrite = FALSE,
                          verbose = FALSE) {
  invisible(lapply(inputs, .check_file))
  .check_output(output, overwrite)
  vrt <- tempfile(fileext = ".vrt")
  on.exit(unlink(vrt), add = TRUE)
  .gdal("buildvrt", inputs, vrt, character(0), verbose)
  .gdal("translate", vrt, output, c("-of", "GTiff", .co_args(gdal_options)), verbose)
}

#' Convert a raster to an XYZ or CSV table
#'
#' Writes one line per cell with the x and y coordinates of the cell centre
#' and its value, with a header line.
#'
#' @param input Path to the input raster.
#' @param output Output path (`.xyz` or `.csv`).
#' @param csv Logical. Use comma separators? Defaults to `TRUE` when `output`
#'   ends in `.csv`.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' out <- tempfile(fileext = ".csv")
#' raster_to_xyz(dem, out)
#' head(utils::read.csv(out))
#' @family raster
#' @export
raster_to_xyz <- function(input,
                          output,
                          csv = tolower(tools::file_ext(output)) == "csv",
                          overwrite = FALSE,
                          verbose = FALSE) {
  .check_file(input)
  .check_output(output, overwrite)
  .gdal("translate", input, output,
        c("-of", "XYZ", "-co", "ADD_HEADER_LINE=YES",
          if (csv) c("-co", "COLUMN_SEPARATOR=,")), verbose)
}
