# Tier 3 diagnosis of the V-catchment CSI shortfall (50 mm/h, n 0.03, seed 1, Itzi reference):
# SIMWE hmax x diffusion_coeff sweep; prints CSI at 0.1 m, outlet Q/rain, channel and bank depth at mid-length.
# Usage: Rscript validation/tier3_vcatchment_diffusion.R
source("validation/tier3_common.R")
base <- file.path(t3_dir, "vcatch10"); cs <- file.path(base, "r050_n003")
dem <- file.path(base, "dem.tif"); area <- terra::ncell(terra::rast(dem)) * 100
lf <- terra::rast(file.path(cs, "lisflood", "out", "res-0001.wd")); terra::ext(lf) <- terra::ext(terra::rast(dem)); terra::crs(lf) <- terra::crs(terra::rast(dem))
lv <- terra::rast(file.path(cs, "itzi", "velocity.tif")); ld <- terra::rast(file.path(cs, "itzi", "depth.tif"))
grid <- expand.grid(hmax = c(2.5, 0.2, 0.1, 0.05), dc = c(1.5, 5))
for (i in seq_len(nrow(grid))) {
  od <- file.path(base, "diffsweep", sprintf("h%.2f_d%.1f", grid$hmax[i], grid$dc[i]))
  sim <- run_flood(dem, 50, od, manning = 0.03, duration = 600, seed = 1, hmax = grid$hmax[i], diffusion_coeff = grid$dc[i])
  v <- terra::rast(file.path(od, "run_velocity_max.tif"))
  m <- compare_fields(sim$depth, v, ld, lv)
  m1 <- m[m$threshold_m == 0.1, ]
  q <- simwe_south_outflow(sim$disch, dem) / (50 / 3.6e6 * area)
  ch <- sim$depth[50, 81][[1]]; bank <- sim$depth[50, 80][[1]]
  cat(sprintf("hmax %.2f dc %.1f: CSI0.1 %.3f wet>0.1 %d (ref %d) relbias %+.3f Q/rain %.3f chan %.3f bank %.3f haz_same %.3f %ds\n",
      grid$hmax[i], grid$dc[i], m1$csi, m1$wet_test, m1$wet_ref, m1$depth_rel_bias, q, ch, bank, m1$hazard_same, round(sim$seconds)))
}
