# Shared helpers for the Tier 3 validation of hazard_pluvial_flood():
# steady-state intercomparison with Itzi and LISFLOOD-FP (see VALIDATION.md).
# Run scripts from the package root, e.g. Rscript validation/tier3_pilot.R
source("validation/tier1_common.R")   # load_all, make_vcatchment, run_flood, append_csv

ref_dir <- "/mnt/ssd2tb/rgeoproc/validation/refmodels"   # temporary env and LISFLOOD-FP build
t3_dir <- "/mnt/ssd2tb/rgeoproc/validation/tier3"        # large outputs (not in git)
dir.create(t3_dir, showWarnings = FALSE, recursive = TRUE)
envrun <- file.path(ref_dir, "envrun.sh")
lisflood_bin <- file.path(ref_dir, "build", "lisflood")

# Edge masks: which domain edges are open (outflow) boundaries.
edge_mask <- function(r,
                      edges) {
  rc <- terra::rowColFromCell(r, seq_len(terra::ncell(r)))
  open <- rep(FALSE, terra::ncell(r))
  if ("N" %in% edges) open <- open | rc[, 1] == 1
  if ("S" %in% edges) open <- open | rc[, 1] == terra::nrow(r)
  if ("W" %in% edges) open <- open | rc[, 2] == 1
  if ("E" %in% edges) open <- open | rc[, 2] == terra::ncol(r)
  open
}

# Constant-rain steady run of Itzi in a fresh GRASS project built from the DEM.
# edges = "sinks": NoData cells of the DEM are sinks (Itzi bctype 4, depth fixed
# at 0, on a DEM filled with the nearest valid elevation minus 1 m; no rain).
run_itzi <- function(dem,
                     manning,
                     rain_mm,
                     edges,
                     duration_s,
                     out_dir,
                     record_s = 900,
                     verbose = TRUE) {
  unlink(out_dir, recursive = TRUE)
  dir.create(out_dir, recursive = TRUE)
  r <- terra::rast(dem)
  bct <- terra::rast(r)
  rain_map <- sprintf("r.mapcalc --q 'rain = %s'", rain_mm)
  if (identical(edges, "sinks")) {
    sink <- is.na(terra::values(r, mat = FALSE))
    terra::values(bct) <- ifelse(sink, 4L, 1L)
    filled <- file.path(out_dir, "dem_filled.tif")
    system2("gdal_fillnodata", c("-q", "-md", "1000", normalizePath(dem), filled), stdout = FALSE)
    if (!file.exists(filled)) stop("gdal_fillnodata failed for ", dem)
    fr <- terra::rast(filled)
    fr <- terra::ifel(bct == 4, fr - 1, fr)
    terra::writeRaster(fr, file.path(out_dir, "dem_sink.tif"), overwrite = TRUE)
    dem <- file.path(out_dir, "dem_sink.tif")
    rain_map <- sprintf("r.mapcalc --q 'rain = if(bctype == 4, 0, %s)'", rain_mm)
  } else {
    terra::values(bct) <- ifelse(edge_mask(r, edges), 2L, 1L)
  }
  terra::writeRaster(bct, file.path(out_dir, "bctype.tif"), datatype = "INT1U", overwrite = TRUE)
  man <- if (is.character(manning)) manning else {
    m <- terra::rast(r); terra::values(m) <- manning   # defined on sink cells too
    terra::writeRaster(m, file.path(out_dir, "n.tif"), overwrite = TRUE); file.path(out_dir, "n.tif")
  }
  hms <- function(s) sprintf("%02d:%02d:%02d", s %/% 3600, (s %% 3600) %/% 60, s %% 60)
  writeLines(c("[time]", paste("duration =", hms(duration_s)), paste("record_step =", hms(record_s)),
               "[input]", "dem = dem", "friction = n", "rain = rain", "bctype = bctype", "bcval = bcvalue",
               "[output]", "prefix = it", "values = water_depth, v, mean_boundary_flow",
               "[statistics]", "stats_file = it.csv", "[options]", "cfl = 0.5", "dtmax = 1",
               # Do not abort on the 5 % default; the error is reported from it.csv instead.
               "max_error = 1"),
             file.path(out_dir, "itzi.ini"))
  writeLines(c("set -e",
               sprintf("r.in.gdal -o --q input=%s output=dem", normalizePath(dem)),
               "g.region raster=dem",
               sprintf("r.in.gdal -o --q input=%s output=n", normalizePath(man)),
               "r.in.gdal -o --q input=bctype.tif output=bctype",
               rain_map,
               "r.mapcalc --q 'bcvalue = 0'",
               "itzi run itzi.ini",
               "last=$(g.list type=raster pattern='it_water_depth_[0-9]*' | sort | tail -1)",
               "lastv=$(g.list type=raster pattern='it_v_[0-9]*' | sort | tail -1)",
               "r.out.gdal --q -c input=$last output=depth.tif format=GTiff type=Float32",
               "r.out.gdal --q -c input=$lastv output=velocity.tif format=GTiff type=Float32"),
             file.path(out_dir, "run.sh"))
  t0 <- Sys.time()
  old <- setwd(out_dir); on.exit(setwd(old))
  system2(envrun, c("grass", "-c", normalizePath(dem), file.path(out_dir, "gdb", "p"), "-e"),
          stdout = "create.log", stderr = "create.log")
  st <- system2(envrun, c("grass", file.path(out_dir, "gdb", "p", "PERMANENT"), "--exec", "bash", "run.sh"),
                stdout = "run.log", stderr = "run.log")
  if (st != 0 || !file.exists("depth.tif")) stop("Itzi failed, see ", file.path(out_dir, "run.log"))
  stats <- utils::read.csv("it.csv")
  msk <- terra::rast(file.path(out_dir, "bctype.tif")) == 4
  list(depth = terra::mask(terra::rast(file.path(out_dir, "depth.tif")), msk, maskvalues = TRUE),
       velocity = terra::mask(terra::rast(file.path(out_dir, "velocity.tif")), msk, maskvalues = TRUE),
       stats = stats, seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}

# Constant-rain steady run of LISFLOOD-FP 8.3, CPU inertial ("acceleration") solver.
run_lisflood <- function(dem,
                         manning,
                         rain_mm,
                         edges,
                         duration_s,
                         out_dir,
                         massint = 60,
                         ncores = 6,
                         extra = character(0)) {
  unlink(out_dir, recursive = TRUE)
  dir.create(out_dir, recursive = TRUE)
  r <- terra::rast(dem)
  terra::writeRaster(r, file.path(out_dir, "dem.asc"), filetype = "AAIGrid", NAflag = -9999, overwrite = TRUE)
  fric <- if (is.character(manning)) {
    terra::writeRaster(terra::rast(manning), file.path(out_dir, "n.asc"), filetype = "AAIGrid",
                       NAflag = -9999, overwrite = TRUE)
    "manningfile\tn.asc"
  } else paste0("fpfric\t", manning)
  writeLines(c("# constant rainfall, mm/h", "2 seconds", sprintf("%s 0", rain_mm),
               sprintf("%s %d", rain_mm, duration_s * 10)), file.path(out_dir, "rain.rain"))
  e <- terra::ext(r)
  side <- c(N = sprintf("N %f %f FREE", e$xmin, e$xmax), S = sprintf("S %f %f FREE", e$xmin, e$xmax),
            W = sprintf("W %f %f FREE", e$ymin, e$ymax), E = sprintf("E %f %f FREE", e$ymin, e$ymax))
  # edges = "sinks": NoData cells drain (drain_nodata) and get no rain.
  bc <- if (identical(edges, "sinks")) c("nodata_elevation\t-9999", "drain_nodata") else {
    writeLines(side[edges], file.path(out_dir, "bc.bci")); "bcifile\tbc.bci"
  }
  writeLines(c("DEMfile\tdem.asc", "resroot\tres", "dirroot\tout", paste("sim_time", duration_s),
               "initial_tstep\t1.0", paste("saveint", duration_s), paste("massint", massint), fric,
               "rainfall\train.rain", bc, "acceleration", "voutput", "elevoff", extra),
             file.path(out_dir, "run.par"))
  t0 <- Sys.time()
  old <- setwd(out_dir); on.exit(setwd(old))
  st <- system2("env", c(sprintf("OMP_NUM_THREADS=%d", ncores), lisflood_bin, "run.par"),
                stdout = "run.log", stderr = "run.log")
  last <- sort(list.files("out", pattern = "^res-[0-9]+\\.wd$"), decreasing = TRUE)[1]
  if (st != 0 || is.na(last)) stop("LISFLOOD-FP failed, see ", file.path(out_dir, "run.log"))
  id <- sub("\\.wd$", "", last)
  depth <- terra::rast(file.path("out", last))
  terra::crs(depth) <- terra::crs(r)
  depth <- terra::mask(depth, r)
  # Face velocities: Vx is ny x (nx+1), Vy is (ny+1) x nx; average to cell centres.
  read_faces <- function(f) as.matrix(utils::read.table(f, skip = 6))
  vx <- read_faces(file.path("out", paste0(id, ".Vx")))
  vy <- read_faces(file.path("out", paste0(id, ".Vy")))
  vxc <- (vx[, -1] + vx[, -ncol(vx)]) / 2
  vyc <- (vy[-1, ] + vy[-nrow(vy), ]) / 2
  vel <- terra::rast(depth)
  terra::values(vel) <- as.vector(t(sqrt(vxc^2 + vyc^2)))
  vel <- terra::mask(vel, r)
  mass <- utils::read.table(file.path("out", "res.mass"), header = TRUE)
  list(depth = depth, velocity = vel, mass = mass,
       seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}

# SIMWE outflow across the southern edge: |Q| times the southward share of the
# local gradient direction (aspect), as in tier1_vcatchment_flux.R.
simwe_south_outflow <- function(disch,
                                dem) {
  asp <- terra::terrain(terra::rast(dem), "aspect", unit = "radians", neighbors = 8)
  asp <- terra::focal(asp, 3, "modal", na.policy = "only", na.rm = TRUE)
  nr <- terra::nrow(disch)
  qm <- terra::as.matrix(disch, wide = TRUE)
  fy <- abs(cos(terra::as.matrix(asp, wide = TRUE)[nr - 1, ]))
  sum(qm[nr, ] * fy, na.rm = TRUE)
}

# Steady-state check of a reference run: outflow over the last `window` s
# relative to rainfall input over the same window.
steady_ratio_itzi <- function(stats,
                              window_rows = 2) {
  s <- utils::tail(stats, window_rows)
  -sum(s$boundary_volume) / sum(s$rainfall_volume)
}
steady_ratio_lisflood <- function(mass,
                                  rain_mm,
                                  area_m2,
                                  window_s = 900) {
  # Outflow from the budget, not from Qout: water removed by drain_nodata is not
  # reported in Qout. Column 12 is the cumulative Rain-(Inf+Evap) volume.
  m <- mass[mass$Time >= max(mass$Time) - window_s, ]
  rain_cum <- m[[12]]
  out_rate <- (diff(range(rain_cum)) - (m$Vol[nrow(m)] - m$Vol[1])) / diff(range(m$Time))
  out_rate / (rain_mm / 1000 / 3600 * area_m2)
}

# Comparison metrics of a test field pair against a reference pair.
compare_fields <- function(d_test,
                           v_test,
                           d_ref,
                           v_ref,
                           thresholds = c(0.01, 0.1, 0.3),
                           exclude = NULL) {
  # exclude: optional raster on the same grid, TRUE (or > 0) where cells are left out
  # of every metric (e.g. closed depressions, which have no steady state).
  dt <- terra::values(d_test, mat = FALSE); dr <- terra::values(d_ref, mat = FALSE)
  vt <- terra::values(v_test, mat = FALSE); vr <- terra::values(v_ref, mat = FALSE)
  dt[is.na(dt)] <- 0; dr[is.na(dr)] <- 0; vt[is.na(vt)] <- 0; vr[is.na(vr)] <- 0
  # Velocity only where the cell holds water: LISFLOOD-FP face velocities averaged to
  # nearly dry cells (< 1 cm) reach thousands of m/s and would dominate the velocity
  # and hazard metrics (Test 5: up to 3,053 m/s).
  vt[dt < 0.01] <- 0; vr[dr < 0.01] <- 0
  if (!is.null(exclude)) {
    ex <- terra::values(exclude, mat = FALSE)
    keep <- is.na(ex) | ex <= 0
    dt <- dt[keep]; dr <- dr[keep]; vt <- vt[keep]; vr <- vr[keep]
  }
  out <- list()
  for (th in thresholds) {
    wt <- dt >= th; wr <- dr >= th
    hits <- sum(wt & wr); fa <- sum(wt & !wr); miss <- sum(!wt & wr)
    both <- wt | wr
    deep <- dr > max(th, 0.1) | dt > max(th, 0.1)
    out[[length(out) + 1]] <- data.frame(
      threshold_m = th, wet_ref = sum(wr), wet_test = sum(wt),
      csi = hits / (hits + fa + miss), hit_rate = hits / (hits + miss), far = fa / max(hits + fa, 1),
      depth_bias_m = mean(dt[both] - dr[both]), depth_rmse_m = sqrt(mean((dt[both] - dr[both])^2)),
      depth_rel_bias = sum(dt[deep] - dr[deep]) / sum(dr[deep]),
      vel_bias_ms = mean(vt[both] - vr[both]), vel_rmse_ms = sqrt(mean((vt[both] - vr[both])^2)),
      # Robust to the isolated spurious velocities of LISFLOOD-FP (shallow edge cells)
      # and SIMWE (deep pits), which dominate the RMSE.
      vel_medad_ms = stats::median(abs(vt[both] - vr[both])))
  }
  hz <- function(d, v) hazard_depth_velocity(d, v)
  ht <- hz(dt, vt); hr <- hz(dr, vr)
  wet <- dr >= 0.01 | dt >= 0.01
  res <- do.call(rbind, out)
  res$hazard_same <- mean(ht[wet] == hr[wet], na.rm = TRUE)
  res$hazard_within1 <- mean(abs(as.integer(ht[wet]) - as.integer(hr[wet])) <= 1, na.rm = TRUE)
  res
}
