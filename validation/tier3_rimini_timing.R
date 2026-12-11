# Bounded cost measurement on Rimini (2 m, 1.29 M valid cells), 50 mm/h, n 0.03, before
# sizing its matrix. Runs on 2 threads while the Test 5 matrix occupies the rest, so the
# wall times are upper bounds. LISFLOOD-FP 2 h simulated (budget outflow/rain per 15 min),
# SIMWE 10 minutes, Itzi 1 h simulated.
source("validation/tier3_common.R")
dem <- file.path(t3_dir, "terrain", "rimini_2m_pad.tif")
case <- file.path(t3_dir, "measure_rimini_2m_pad")
rain_mm <- 50; n <- 0.03
area <- terra::global(!is.na(terra::rast(dem)), "sum")[[1]] * prod(terra::res(terra::rast(dem)))

lf <- run_lisflood(dem, n, rain_mm, "sinks", 2 * 3600, file.path(case, "lisflood"), massint = 300,
                   ncores = 2, extra = "cfl\t0.5")
m <- lf$mass
for (t in seq(900, 7200, 900)) {
  w <- m[m$Time > t - 900 & m$Time <= t, ]
  cat(sprintf("%5.2f h  outflow/rain %.3f  min dt %.3f\n", t / 3600,
              steady_ratio_lisflood(w, rain_mm, area, 900), min(w$MinTstep)))
}
cat("LISFLOOD-FP:", round(lf$seconds), "s wall for 2 h simulated\n")

sim <- run_flood(dem, rain_mm, file.path(case, "simwe"), manning = n, duration = 10, seed = 1, ncores = 2)
cat("SIMWE:", round(sim$seconds), "s wall for 10 min, last minute =", sim$last_minute, "\n")

it <- run_itzi(dem, n, rain_mm, "sinks", 3600, file.path(case, "itzi"), record_s = 900)
cat("Itzi:", round(it$seconds), "s wall for 1 h simulated\n")
print(it$stats[, c("simulation_time", "boundary_volume", "rainfall_volume", "domain_volume", "percent_error")])
