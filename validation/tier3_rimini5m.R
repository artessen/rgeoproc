# Tier 3, Rimini at 5 m: fixed-time intercomparison (no steady state).
# The 2 m timing run showed that Rimini drains about a fifth of the rain after 2 h
# (LISFLOOD-FP) and that SIMWE at 2 m costs about 0.5 h of wall time per simulated
# minute, so the case is compared at fixed times (1 h and 2 h, 50 mm/h, n 0.03) on
# the DTM averaged to 5 m. SIMWE exports maxima over [0, T] only. The references give
# depth at T and, for LISFLOOD-FP, the maximum over [0, T] as well, which measures how
# far a monotonic-filling reading of the SIMWE maximum is from the state at T.
#   Rscript validation/tier3_rimini5m.R terrain
#   Rscript validation/tier3_rimini5m.R refs
#   Rscript validation/tier3_rimini5m.R simwe <minutes>
#   Rscript validation/tier3_rimini5m.R metrics
source("validation/tier3_common.R")
Sys.setenv(GDAL_PAM_ENABLED = "NO")

rain_mm <- 50; n <- 0.03; times_min <- c(60, 120)
base <- file.path(t3_dir, "rimini5m")
dem <- file.path(t3_dir, "terrain", "rimini_5m_pad.tif")
args <- commandArgs(TRUE)

if (args[1] == "terrain") {
  # Reading... the 2 m DTM before padding (see tier3_terrain.R)
  r2 <- terra::rast(file.path(t3_dir, "terrain", "rimini_2m.tif"))
  # Processing... block average to 5 m on the same origin, trim, one NoData cell around
  # Extent widened to whole 5 m cells: terra::rast(ext, resolution) otherwise stretches the
  # cells to fit (4.998 m), which LISFLOOD-FP's rounded ASCII header no longer matches.
  e <- terra::ext(r2)
  # Origin snapped to multiples of 5 m as well: LISFLOOD-FP stores it in single precision.
  e5 <- terra::ext(5 * floor(e$xmin / 5), 5 * ceiling(e$xmax / 5),
                   5 * floor(e$ymin / 5), 5 * ceiling(e$ymax / 5))
  tmpl <- terra::rast(e5, resolution = 5, crs = terra::crs(r2))
  r5 <- terra::resample(r2, tmpl, method = "average")
  r5 <- terra::extend(terra::trim(r5, padding = 2), 1)
  # Writing...
  terra::writeRaster(r5, dem, overwrite = TRUE, NAflag = -9999)
  cat("rimini_5m_pad:", terra::nrow(r5), "x", terra::ncol(r5), "cells,",
      sum(!is.na(terra::values(r5))), "valid\n")
} else if (args[1] == "refs") {
  area <- terra::global(!is.na(terra::rast(dem)), "sum")[[1]] * prod(terra::res(terra::rast(dem)))
  for (tm in times_min) {
    cd <- file.path(base, sprintf("t%03d", tm))
    lf <- run_lisflood(dem, n, rain_mm, "sinks", tm * 60, file.path(cd, "lisflood"), massint = 300,
                       ncores = 2, extra = "cfl\t0.5")
    terra::writeRaster(lf$depth, file.path(cd, "lisflood", "depth.tif"), overwrite = TRUE)
    terra::writeRaster(lf$velocity, file.path(cd, "lisflood", "velocity.tif"), overwrite = TRUE)
    mx <- terra::rast(file.path(cd, "lisflood", "out", "res.max"))
    terra::crs(mx) <- terra::crs(terra::rast(dem))
    terra::writeRaster(terra::mask(mx, terra::rast(dem)), file.path(cd, "lisflood", "depth_max.tif"),
                       overwrite = TRUE)
    cat(sprintf("LISFLOOD-FP %d min: %.0f s, outflow/rain over last 15 min %.3f\n", tm, lf$seconds,
                steady_ratio_lisflood(lf$mass, rain_mm, area, 900)))
    it <- run_itzi(dem, n, rain_mm, "sinks", tm * 60, file.path(cd, "itzi"), record_s = 900)
    cat(sprintf("Itzi %d min: %.0f s, outflow/rain over last 15 min %.3f\n", tm, it$seconds,
                steady_ratio_itzi(it$stats, 1)))
  }
} else if (args[1] == "simwe") {
  tm <- as.integer(args[2])
  sim <- run_flood(dem, rain_mm, file.path(base, sprintf("t%03d", tm), "simwe_s01"), manning = n,
                   duration = tm, seed = 1, ncores = 8)
  cat(sprintf("SIMWE %d min: %.0f s, steady %s, last minute %s\n", tm, sim$seconds, sim$steady,
              sim$last_minute))
} else if (args[1] == "metrics") {
  out_met <- "tier3_rimini5m_metrics.csv"
  unlink(file.path(res_dir, out_met))
  rd <- function(f) terra::mask(terra::rast(f), terra::rast(dem))
  for (tm in times_min) {
    cd <- file.path(base, sprintf("t%03d", tm))
    # Reading...
    lf <- list(depth = rd(file.path(cd, "lisflood", "depth.tif")), velocity = rd(file.path(cd, "lisflood", "velocity.tif")))
    it <- list(depth = rd(file.path(cd, "itzi", "depth.tif")), velocity = rd(file.path(cd, "itzi", "velocity.tif")))
    lf_max <- rd(file.path(cd, "lisflood", "depth_max.tif"))
    # Processing... reference pair, max-versus-state gap, then SIMWE against each reference
    rows <- list(cbind(minutes = tm, test = "lisflood", ref = "itzi",
                       compare_fields(lf$depth, lf$velocity, it$depth, it$velocity)),
                 cbind(minutes = tm, test = "lisflood_max", ref = "lisflood",
                       compare_fields(lf_max, lf$velocity, lf$depth, lf$velocity)))
    sd <- file.path(cd, "simwe_s01")
    if (file.exists(file.path(sd, "run_depth_max.tif"))) {
      sw <- list(depth = rd(file.path(sd, "run_depth_max.tif")), velocity = rd(file.path(sd, "run_velocity_max.tif")))
      for (nm in c("lisflood", "itzi")) {
        rf <- if (nm == "lisflood") lf else it
        rows[[length(rows) + 1]] <- cbind(minutes = tm, test = "simwe", ref = nm,
                                          compare_fields(sw$depth, sw$velocity, rf$depth, rf$velocity))
      }
    }
    # Writing...
    for (x in rows) append_csv(x, out_met)
  }
  print(utils::read.csv(file.path(res_dir, out_met))[, c("minutes", "test", "ref", "threshold_m", "csi",
                                                         "hit_rate", "far", "depth_rel_bias")])
}
