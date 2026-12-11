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
#' @examples
#' \dontrun{
#' # Needs GRASS GIS (>= 8) and the rgrass package
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' raster_watershed(dem, out_dir = tempfile(), threshold = 50)
#' }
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
#' @examples
#' \dontrun{
#' # Needs GRASS GIS (>= 8) and the rgrass package
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' contours <- sf::st_as_sf(terra::as.contour(terra::rast(dem), nlevels = 10))
#' cf <- tempfile(fileext = ".gpkg")
#' sf::st_write(contours, cf, quiet = TRUE)
#' raster_from_contours(cf, "level", tempfile(fileext = ".tif"), ref = dem)
#' }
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

#' Depth of closed depressions in a DEM (GRASS GIS)
#'
#' Fills the depressions of a DEM with GRASS `r.fill.dir` and returns the
#' fill depth (filled minus original elevation): a quick "bathtub"
#' screening of where runoff ponds and how deep it can get before spilling.
#' It ignores rainfall amount, infiltration and flow dynamics; use
#' [hazard_pluvial_flood()] for those.
#'
#' @param dem Path to the DEM (projected CRS, metres).
#' @param output Output GeoTIFF path.
#' @param min_depth Depths below this value (m) are set to 0, to drop noise.
#' @param volume Logical. Also return a data frame with the total storage
#'   volume (m\eqn{^3}) and ponded area (m\eqn{^2})?
#' @inheritParams raster_compress
#' @return The output path (invisibly), or with `volume = TRUE` a list with
#'   `output`, `volume_m3` and `area_m2`.
#' @examples
#' \dontrun{
#' # Needs GRASS GIS (>= 8) and the rgrass package
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' raster_depressions(dem, tempfile(fileext = ".tif"), volume = TRUE)
#' }
#' @family grass
#' @export
raster_depressions <- function(dem,
                               output,
                               min_depth = 0,
                               volume = FALSE,
                               gdal_options = gdal_co(predictor = 3),
                               overwrite = FALSE,
                               verbose = FALSE) {
  .check_file(dem)
  .check_output(output, overwrite)
  if (terra::is.lonlat(terra::rast(dem))) stop("'dem' must be in a projected CRS (metres).", call. = FALSE)
  ow <- c("quiet", "overwrite")
  .with_grass(dem, verbose = verbose, {
    .g("r.in.gdal", c("o", "quiet"), input = dem, output = "dem", verbose = verbose)
    .g("g.region", "quiet", raster = "dem", verbose = verbose)
    .g("r.fill.dir", ow, input = "dem", output = "dem_filled", direction = "dem_dir", verbose = verbose)
    .g("r.mapcalc", ow, expression = sprintf("sink = if(dem_filled - dem > %s, dem_filled - dem, 0)",
                                             .num(min_depth)), verbose = verbose)
    .g("r.out.gdal", ow, input = "sink", output = output, format = "GTiff", type = "Float32",
       createopt = paste(gdal_options, collapse = ","), verbose = verbose)
  })
  if (!volume) return(invisible(output))
  d <- terra::rast(output)
  a <- prod(terra::res(d))
  list(output = output,
       volume_m3 = terra::global(d, "sum", na.rm = TRUE)$sum * a,
       area_m2 = terra::global(d > 0, "sum", na.rm = TRUE)$sum * a)
}

#' Steady-state surface-water flooding with GRASS r.sim.water
#'
#' Routes a sustained rainfall excess rate over a DEM with the SIMWE
#' path-sampling model (GRASS `r.sim.water`) until the flow reaches steady
#' state, and writes the equilibrium water depth, discharge and flow
#' velocity (as maxima over the run, which converge to the steady state).
#' The result answers "how deep and fast does surface water get if this
#' rainfall rate lasts long enough", not "what happens during this storm".
#'
#' @section What SIMWE represents:
#' SIMWE solves the shallow overland flow continuity equation with Manning
#' flow by releasing walkers weighted by the rainfall excess rate and
#' accumulating their paths. It accumulates the Manning flux quantity
#' \eqn{h^{5/3}} and reports depth as its 3/5 power, and it moves walkers
#' with the Manning velocity of a 1 m deep flow. Two consequences follow,
#' both checked in the GRASS 8.4.2 source and on a synthetic plane:
#'
#' * **The steady state is consistent.** On a uniform plane, steady discharge
#'   matched rain times contributing area (80 to 88 %, the shortfall being
#'   lateral diffusion out of a narrow test strip) and depth matched the
#'   Manning relation \eqn{h = (q n / \sqrt{S})^{3/5}} to within 1 %.
#' * **The approach to steady state is not a physical hydrograph.** Water
#'   moves too fast in the rising limb, stored volume can exceed the rain
#'   fallen so far, and output times are iterations times four internal time
#'   steps. Do not read intermediate time steps as the state of the flood at
#'   that time, and do not use the result for storms shorter than the time
#'   runoff needs to cross the area, where it overestimates flooding.
#'
#' The run ends early once all walkers have left the area, i.e. once steady
#' state is reached; the result then carries `steady_state = TRUE`. If the
#' run reaches `duration` first, a warning says that steady state was not
#' confirmed: increase `duration`.
#'
#' * **Closed depressions never reach steady state.** Walkers that fall into a
#'   pit never leave, so its depth keeps growing with `duration`, past the
#'   spill level (in the validation, to 1.2 times the fill depth after 480
#'   SIMWE minutes, with a maximum twice the pit depth). On terrain with
#'   closed depressions the run ends at `duration` with
#'   `steady_state = FALSE`, and depths inside the depressions are not
#'   meaningful. Use [raster_depressions()] for the ponding depth (filled to
#'   the spill level) and read this function's results outside them.
#'
#' @section Inputs and derived outputs:
#' Rainfall excess is computed as \eqn{\max(rain - infiltration, 0)} in every
#' cell, and the same infiltration rate is applied by the model to runoff
#' flowing over each cell. Infiltration is constant, as the steady-state
#' framing requires; the Green-Ampt conductivity from [soil_green_ampt()]
#' (cm/h, multiply by 10 for mm/h) is a defensible long-term rate.
#'
#' Velocity is not a SIMWE output. It is derived as
#' \eqn{v = Q / (h \, \Delta x)} from discharge \eqn{Q}, depth \eqn{h} and
#' cell width \eqn{\Delta x}, in cells deeper than `min_depth_velocity`.
#' Depth and velocity can be combined with [hazard_depth_velocity()].
#'
#' SIMWE is a Monte Carlo method: results depend on the number of walkers and
#' the random seed (set by `seed` for reproducibility). Runtime grows quickly
#' with grid size: on real terrain at fine resolution it is slower than the
#' inertial models it might screen for (Environment Agency Test 5 at 10 m:
#' 4 to 8 h on 8 threads, against under 1 h for LISFLOOD-FP).
#'
#' @section Validation and where to use it:
#' The function was compared with two inertial shallow-water models
#' (LISFLOOD-FP 8.3 and Itzi 26.6), which agree with each other on every case
#' (`validation/TIER3_REPORT.md` in the source repository).
#'
#' * **Use it** for steady sheet and channel flow on terrain that drains
#'   freely: hillslopes and incised channels without closed depressions, flat
#'   reaches or hydraulic controls downstream. On a tilted V-catchment at
#'   Manning's n 0.03 and 20 or 50 mm/h it met all acceptance criteria
#'   (critical success index at 0.1 m of 0.76 to 0.93, hazard class identical
#'   in 99 % of wet cells), with channel depth about 15 to 20 % too high.
#'   The channel bias depends on resolution: on the same terrain it was +12 to
#'   +13 % with 20 m cells and +53 to +55 % with 5 m cells, so a finer grid
#'   does not bring the result closer to an inertial model.
#' * **Do not use it** on valley floors, floodplains, urban terrain or
#'   anywhere water ponds or backs up. SIMWE moves water down the terrain
#'   gradient and has no backwater, so water ponded upstream of a constriction
#'   is missed: on the Test 5 valley it found 0.13 to 0.20 of the reference
#'   flood extent at 0.1 m (depth about 80 % too low), and on an urban LiDAR
#'   DTM (Rimini, 5 m) 0.23 to 0.27. Use an inertial model there, and
#'   [raster_depressions()] for ponding in closed depressions.
#' * Changing `hmax` or `diffusion_coeff` does not remove this limitation:
#'   values that widen the flood extent also lose water through the domain
#'   edges (sensitivity study in `validation/TIER4_REPORT.md`).
#'

#' @param dem Path to the DEM (projected CRS, metres).
#' @param rain Rainfall intensity in mm/h: a number or a raster path.
#' @param duration Upper bound of the run, in SIMWE minutes (as labelled by
#'   `r.sim.water`). The run stops earlier at steady state.
#' @param out_dir Output directory.
#' @param prefix Output file name prefix. Defaults to the DEM file name.
#' @param infiltration Infiltration rate in mm/h: `NULL` (none), a number or
#'   a raster path.
#' @param manning Manning's roughness: a number or a raster path.
#' @param output_step Interval, in SIMWE minutes, of the time series used
#'   for the maxima (and written when `save_series = TRUE`). SIMWE does not
#'   write its final state when writing a time series, so the last output can
#'   precede the steady state by up to one interval: keep the default of 1.
#'   On a test plane, a 5-minute interval read 65 % of the steady outflow.
#' @param nwalkers Number of walkers. Defaults to 25 per valid (non-NoData)
#'   DEM cell, so a DEM with a large NoData area (e.g. a catchment clipped
#'   out of its bounding box) does not get walkers for cells that carry no
#'   water. In the Tier 1
#'   validation (VALIDATION.md), the GRASS default of 2 per cell overestimated
#'   steady depth by about 7 % with 5 % spread between seeds, while 25 per
#'   cell stayed within about 2 % of the analytical depth. Run time grows
#'   linearly with the number of walkers.
#' @param diffusion_coeff,hmax SIMWE diffusion constant and threshold water
#'   depth (m) for diffusion. The defaults (1.5 and a quarter of the cell
#'   size) come from the R_raster flood modelling script.
#' @param min_depth_velocity Depth (m) below which velocity is set to 0.
#' @param save_series Logical. Also write every time step?
#' @param seed Random seed.
#' @param ncores Number of threads for `r.sim.water`.
#' @inheritParams raster_compress
#' @return Invisibly, a named character vector of the written paths
#'   (`depth_max`, `discharge_max`, `velocity_max`, then the series if
#'   saved), with attributes `steady_state` (logical) and `last_minute` (last
#'   SIMWE output time). Depth in m, discharge in m\eqn{^3}/s, velocity in
#'   m/s.
#' @examples
#' \dontrun{
#' # Needs GRASS GIS (>= 8) and the rgrass package
#' dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
#' res <- hazard_pluvial_flood(dem, rain = 50, duration = 120, out_dir = tempfile(),
#'                             output_step = 10)
#' attr(res, "steady_state")
#' }
#' @family grass
#' @family hazard
#' @export
hazard_pluvial_flood <- function(dem,
                                 rain,
                                 duration,
                                 out_dir,
                                 prefix = NULL,
                                 infiltration = NULL,
                                 manning = 0.1,
                                 output_step = 1,
                                 nwalkers = NULL,
                                 diffusion_coeff = 1.5,
                                 hmax = NULL,
                                 min_depth_velocity = 0.01,
                                 save_series = FALSE,
                                 seed = 1,
                                 ncores = 1,
                                 gdal_options = gdal_co(predictor = 3),
                                 overwrite = FALSE,
                                 verbose = FALSE) {
  .check_file(dem)
  r <- terra::rast(dem)
  if (terra::is.lonlat(r)) stop("'dem' must be in a projected CRS (metres).", call. = FALSE)
  stopifnot(duration > 0, output_step > 0, output_step <= duration)
  if (is.null(prefix)) prefix <- basename(tools::file_path_sans_ext(dem))
  if (is.null(hmax)) hmax <- mean(terra::res(r)) / 4
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  out <- file.path(out_dir, paste0(prefix, c("_depth_max.tif", "_discharge_max.tif", "_velocity_max.tif")))
  names(out) <- c("depth_max", "discharge_max", "velocity_max")
  invisible(lapply(out, .check_output, overwrite = overwrite))
  dx <- mean(terra::res(r))
  ow <- c("quiet", "overwrite")
  # Inputs given as rasters are imported; numbers are used as constants.
  as_map <- function(x, name) {
    if (is.null(x)) return(NULL)
    if (is.numeric(x)) return(.num(x))
    .g("r.in.gdal", c("o", "quiet"), input = .check_file(x), output = paste0(name, "_in"), verbose = verbose)
    .g("r.resamp.interp", ow, input = paste0(name, "_in"), output = name, method = "nearest", verbose = verbose)
    name
  }
  series <- character(0)
  zero_runoff <- FALSE
  steady <- TRUE
  last_minute <- 0
  .with_grass(dem, verbose = verbose, {
    .g("r.in.gdal", c("o", "quiet"), input = dem, output = "dem", verbose = verbose)
    .g("g.region", "quiet", raster = "dem", verbose = verbose)
    # -e: compute derivatives at the edges too, otherwise the outer ring of
    # cells is NULL and drops out of the simulation.
    .g("r.slope.aspect", c(ow, "e"), elevation = "dem", dx = "dem_dx", dy = "dem_dy", verbose = verbose)
    rain_m <- as_map(rain, "rain")
    infil_m <- as_map(infiltration, "infil")
    man_m <- as_map(manning, "man")
    # Rainfall excess = max(rain - infiltration, 0)
    .g("r.mapcalc", ow, expression = sprintf("excess = max(%s - %s, 0)", rain_m,
                                             if (is.null(infil_m)) "0" else infil_m), verbose = verbose)
    uni <- rgrass::execGRASS("r.univar", flags = c("g", "quiet"), map = "excess", intern = TRUE)
    if (as.numeric(sub("^max=", "", grep("^max=", uni, value = TRUE))) <= 0) {
      warning("Infiltration is at least the rainfall everywhere: no runoff, outputs are zero.",
              call. = FALSE)
      for (v in names(out)) {
        .g("r.mapcalc", ow, expression = paste(v, "= float(0)"), verbose = verbose)
        .g("r.out.gdal", ow, input = v, output = out[[v]], format = "GTiff", type = "Float32",
           createopt = paste(gdal_options, collapse = ","), verbose = verbose)
      }
      zero_runoff <- TRUE
    }
    if (!zero_runoff) {
      args <- list(elevation = "dem", dx = "dem_dx", dy = "dem_dy", rain = "excess",
                   depth = "depth", discharge = "disch", niterations = as.integer(duration),
                   output_step = as.integer(output_step), diffusion_coeff = diffusion_coeff,
                   hmax = hmax, random_seed = as.integer(seed), nprocs = as.integer(ncores))
      if (!is.null(infil_m)) {
        if (is.numeric(infiltration)) args$infil_value <- infiltration else args$infil <- infil_m
      }
      if (is.numeric(manning)) args$man_value <- manning else args$man <- man_m
      if (is.null(nwalkers)) nwalkers <- .default_nwalkers(r)
      args$nwalkers <- as.integer(nwalkers)
      do.call(.g, c(list("r.sim.water", c("t", ow)), args, verbose = verbose))
      # Time series names: depth.<minute>, disch.<minute>
      maps <- rgrass::execGRASS("g.list", type = "raster", pattern = "depth.*", intern = TRUE)
      steps <- sort(as.integer(sub("^depth\\.", "", maps)))
      steps <- steps[!is.na(steps)]
      if (length(steps) == 0) stop("r.sim.water produced no output maps: 'duration' or 'output_step' is too short ",
                                        "for the SIMWE time step. Increase them.", call. = FALSE)
      last_minute <- max(steps)
      # SIMWE leaves its loop once every walker has left the area: steady state.
      # A run that uses its full duration ends at duration - 1 (iteration-based
      # labels), so require a margin of two output steps.
      steady <- last_minute + 2 * output_step <= duration
      if (!steady) {
        warning("The run reached 'duration' (", duration, " SIMWE minutes) before all walkers left ",
                "the area: steady state is not confirmed. Increase 'duration'.", call. = FALSE)
      }
      tag <- function(base, s) sprintf("%s.%0*d", base, nchar(maps[1]) - nchar("depth."), s)
      for (s in steps) {
        .g("r.mapcalc", ow, expression = sprintf("vel.%d = if(%s > %s, %s / (%s * %s), 0)", s,
                                                 tag("depth", s), .num(min_depth_velocity),
                                                 tag("disch", s), tag("depth", s), .num(dx)),
           verbose = verbose)
      }
      for (v in list(c("depth", "depth_max"), c("disch", "discharge_max"), c("vel", "velocity_max"))) {
        inp <- if (v[1] == "vel") paste0("vel.", steps) else tag(v[1], steps)
        .g("r.series", ow, input = paste(inp, collapse = ","), output = v[2], method = "maximum",
           verbose = verbose)
        .g("r.out.gdal", ow, input = v[2], output = out[[v[2]]], format = "GTiff", type = "Float32",
           createopt = paste(gdal_options, collapse = ","), verbose = verbose)
      }
      if (save_series) {
        for (s in steps) {
          for (v in list(c(tag("depth", s), "depth"), c(tag("disch", s), "discharge"), c(paste0("vel.", s), "velocity"))) {
            f <- file.path(out_dir, sprintf("%s_%s_%04dmin.tif", prefix, v[2], s))
            .check_output(f, overwrite)
            .g("r.out.gdal", ow, input = v[1], output = f, format = "GTiff", type = "Float32",
               createopt = paste(gdal_options, collapse = ","), verbose = verbose)
            series <- c(series, f)
          }
        }
      }
    }
  })
  res <- c(out, series)
  attr(res, "steady_state") <- steady
  attr(res, "last_minute") <- last_minute
  invisible(res)
}

# Default SIMWE walker number: 25 per valid DEM cell (Tier 1 validation).
# Counting NoData cells too gave 5.5 times too many walkers on a clipped valley.
.default_nwalkers <- function(r,
                              per_cell = 25) {
  n_valid <- terra::global(!is.na(r[[1]]), "sum", na.rm = TRUE)[[1]]
  max(as.integer(per_cell * n_valid), 1L)
}
