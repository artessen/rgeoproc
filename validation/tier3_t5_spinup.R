# Time to steady state on the Environment Agency Test 5 valley with LISFLOOD-FP
# (50 mm/h, n 0.03, NoData edges as sinks, 48 h). Prints the budget-based
# outflow over rain every 2 h, to size the Tier 3 runs on this terrain.
source("validation/tier3_common.R")
dem <- file.path(t3_dir, "terrain", "ea_test5_10m.tif")
rain_mm <- 50
lf <- run_lisflood(dem, 0.03, rain_mm, "sinks", 48 * 3600, file.path(t3_dir, "t5_spinup", "lisflood"), massint = 600)
area <- terra::global(!is.na(terra::rast(dem)), "sum")[[1]] * 100
m <- lf$mass
for (t in seq(2, 48, 2) * 3600) {
  w <- m[m$Time > t - 3600 & m$Time <= t, ]
  cat(sprintf("%2d h  outflow/rain %.3f  stored %.3e m3\n", t / 3600, steady_ratio_lisflood(w, rain_mm, area, 3600), w$Vol[nrow(w)]))
}
cat("LISFLOOD-FP:", round(lf$seconds), "s wall\n")
