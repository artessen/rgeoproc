# Wrappers around GRASS GIS modules (optional: needs GRASS >= 8 and 'rgrass').

#' Delineate catchments and streams from a DEM (GRASS GIS)
#'
#' Runs GRASS `r.watershed` on a DEM and writes the catchments (polygons) and
#' the stream network (lines). With `points`, also delineates the upstream
#' catchment of each point (`r.water.outlet`) and the streams inside it.
#'
#' @param dem Path to the DEM raster (projected CRS recommended).
#' @param out_dir Output directory. Defaults to the DEM's directory.
#' @param points Optional point layer (path or `sf`) of outlets.
#' @param flow Flow routing: `"MFD"` (multiple flow direction, default) or
#'   `"SFD"` (single flow direction, D8).
#' @param threshold Minimum size of an exterior watershed basin, in cells.
#' @param fill_sinks Logical. Fill depressions with `r.fill.dir` first?
#' @param overwrite Logical. Replace existing outputs?
#' @param verbose Logical. Show GRASS messages?
#' @return A named character vector of output paths, invisibly:
#'   `<dem>_catchments.gpkg`, `<dem>_streams.gpkg` and, for each point `i`,
#'   `<dem>_catchment_<i>.gpkg` and `<dem>_streams_<i>.gpkg`.
#' @family grass
#' @export
raster_watershed <- function(dem,
                             out_dir = dirname(dem),
                             points = NULL,
                             flow = c("MFD", "SFD"),
                             threshold = 10000,
                             fill_sinks = FALSE,
                             overwrite = FALSE,
                             verbose = FALSE) {
  .check_file(dem)
  flow <- match.arg(flow)
  stem <- file.path(out_dir, basename(tools::file_path_sans_ext(dem)))
  out <- c(catchments = paste0(stem, "_catchments.gpkg"), streams = paste0(stem, "_streams.gpkg"))
  invisible(lapply(out, .check_output, overwrite = overwrite))
  pts <- if (!is.null(points)) sf::st_coordinates(.match_crs(.read_vector(points), terra::rast(dem))) else NULL
  ow <- c("quiet", "overwrite")
  .with_grass(dem, verbose = verbose, {
    .g("r.in.gdal", c("o", "quiet"), input = dem, output = "dem", verbose = verbose)
    .g("g.region", "quiet", raster = "dem", verbose = verbose)
    if (fill_sinks) {
      .g("r.fill.dir", ow, input = "dem", output = "dem_filled", direction = "dem_dir", verbose = verbose)
      .g("g.rename", ow, raster = "dem_filled,dem", verbose = verbose)
    }
    .g("r.watershed", c(if (flow == "SFD") "s", ow), elevation = "dem", drainage = "flowdir",
       basin = "catch", stream = "stream", threshold = threshold, verbose = verbose)
    .grass_out_vect("catch", "area", "catchment", out[["catchments"]], verbose)
    .g("r.thin", ow, input = "stream", output = "stream_thin", verbose = verbose)
    .grass_out_vect("stream_thin", "line", "stream", out[["streams"]], verbose)
    if (!is.null(pts)) {
      for (i in seq_len(nrow(pts))) {
        ci <- paste0(stem, "_catchment_", i, ".gpkg")
        si <- paste0(stem, "_streams_", i, ".gpkg")
        .g("r.water.outlet", ow, input = "flowdir", output = paste0("catch_", i),
           coordinates = pts[i, 1:2], verbose = verbose)
        .grass_out_vect(paste0("catch_", i), "area", "catchment", ci, verbose)
        .g("v.overlay", ow, ainput = "stream_thin_v", atype = "line", binput = paste0("catch_", i, "_v"),
           operator = "and", output = paste0("stream_", i), olayer = "0,1,0", verbose = verbose)
        .g("v.out.ogr", ow, input = paste0("stream_", i), type = "line", format = "GPKG",
           output = si, verbose = verbose)
        out <- c(out, stats::setNames(c(ci, si), paste0(c("catchment_", "streams_"), i)))
      }
    }
  })
  invisible(out)
}

# Vectorise a GRASS raster, tidy its attributes and export it to a GeoPackage.
.grass_out_vect <- function(rmap,
                            type,
                            column,
                            output,
                            verbose) {
  vmap <- paste0(rmap, "_v")
  ow <- c("quiet", "overwrite")
  .g("r.to.vect", ow, input = rmap, output = vmap, type = type, verbose = verbose)
  .g("v.db.dropcolumn", "quiet", map = vmap, columns = "label", verbose = verbose)
  .g("v.db.renamecolumn", "quiet", map = vmap, column = paste0("value,", column), verbose = verbose)
  if (file.exists(output)) unlink(output)
  .g("v.out.ogr", ow, input = vmap, type = type, format = "GPKG", output = output, verbose = verbose)
}

#' Interpolate a DEM from contour lines (GRASS GIS)
#'
#' Interpolates a surface from contour lines with GRASS `v.surf.rst`
#' (regularised spline with tension).
#'
#' @param contours Path to a line vector file of contours.
#' @param field Name of the elevation attribute of `contours`.
#' @param output Output GeoTIFF path.
#' @param ref Optional reference raster: the output takes its extent and
#'   resolution (it must share the CRS of `contours`).
#' @param res Output resolution in map units, required when `ref` is `NULL`.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @family grass
#' @export
raster_from_contours <- function(contours,
                                 field,
                                 output,
                                 ref = NULL,
                                 res = NULL,
                                 gdal_options = gdal_co(predictor = 3),
                                 overwrite = FALSE,
                                 verbose = FALSE) {
  .check_file(contours)
  .check_output(output, overwrite)
  if (is.null(ref) && is.null(res)) stop("Provide either 'ref' or 'res'.", call. = FALSE)
  .with_grass(contours, verbose = verbose, {
    .g("v.in.ogr", c("o", "quiet"), input = contours, output = "contours", verbose = verbose)
    if (!is.null(ref)) {
      r <- terra::rast(.check_file(ref))
      e <- as.vector(terra::ext(r))
      .g("g.region", "quiet", n = .num(e[["ymax"]]), s = .num(e[["ymin"]]), e = .num(e[["xmax"]]),
         w = .num(e[["xmin"]]), ewres = .num(terra::res(r)[1]), nsres = .num(terra::res(r)[2]),
         verbose = verbose)
    } else {
      .g("g.region", c("a", "quiet"), vector = "contours", res = .num(res), verbose = verbose)
    }
    .g("v.surf.rst", c("quiet", "overwrite"), input = "contours", zcolumn = field,
       elevation = "dem", verbose = verbose)
    .g("r.out.gdal", c("quiet", "overwrite"), input = "dem", output = output, format = "GTiff",
       createopt = paste(gdal_options, collapse = ","), verbose = verbose)
  })
  invisible(output)
}
