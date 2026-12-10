# Test 5 sizing, second round. Usage: Rscript validation/tier3_t5_measure2.R lisflood|simwe
# lisflood: 20 mm/h, n 0.03, cfl 0.5, 36 h, NoData sinks; prints budget outflow/rain and
#           volume error every hour (stability check for the slowest rain rate).
# simwe:    50 mm/h, n 0.03, seed 1, corrected walker default, 8 threads, duration 600.
source("validation/tier3_common.R")
what <- commandArgs(TRUE)[1]
dem <- file.path(t3_dir, "terrain", "ea_test5_10m.tif")
area <- terra::global(!is.na(terra::rast(dem)), "sum")[[1]] * 100
if (what == "lisflood") {
  lf <- run_lisflood(dem, 0.03, 20, "sinks", 36 * 3600, file.path(t3_dir, "t5_cfl05_r20", "lisflood"),
                     massint = 600, extra = "cfl\t0.5")
  m <- lf$mass
  for (t in seq(1, 36) * 3600) {
    w <- m[m$Time > t - 3600 & m$Time <= t, ]
    cat(sprintf("%2d h  outflow/rain %.3f  Verror sum %.0f m3  min dt %.3f\n", t / 3600,
                steady_ratio_lisflood(w, 20, area, 3600), sum(w$Verror), min(w$MinTstep)))
  }
  cat("LISFLOOD-FP:", round(lf$seconds), "s wall\n")
} else {
  sim <- run_flood(dem, 50, file.path(t3_dir, "t5_simwe_s01"), manning = 0.03, duration = 600, seed = 1, ncores = 8)
  cat("SIMWE:", round(sim$seconds), "s wall, steady =", sim$steady, ", last minute =", sim$last_minute, "\n")
}
