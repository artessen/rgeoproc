# Tier 4 (slim): one-at-a-time sensitivity of hazard_pluvial_flood() on the V-catchment,
# 50 mm/h, n 0.03 and 0.1, seed 1 (Tier 3 seed spread < 0.001 in CSI). Factors around the
# defaults (hmax = res/4, diffusion_coeff = 1.5, nwalkers = 25 per valid cell, 10 m):
#   hmax 0.2, 0.5, 1, 2.5, 5 m; diffusion_coeff 0.8, 1.5, 3; nwalkers 5, 10, 25, 50 per
#   cell; resolution 5, 10, 20 m (LISFLOOD-FP reference run at each resolution).
# Reference at 10 m: the Tier 3 Itzi run. Writes validation/results/tier4_vcatchment.csv.
# Usage: Rscript validation/tier4_vcatchment.R
source("validation/tier3_common.R")

rain_mm <- 50
base <- file.path(t3_dir, "..", "tier4", "vcatch")
dir.create(base, showWarnings = FALSE, recursive = TRUE)
out <- "tier4_vcatchment.csv"
unlink(file.path(res_dir, out))

# Mid-length depth in the channel and in the first bank cell outside it.
chan_bank <- function(d) {
  xy <- terra::xyFromCell(d, seq_len(terra::ncell(d)))
  w <- terra::xmax(d)
  row <- terra::rowFromY(d, 500)
  cells <- terra::cellFromRowCol(d, row, seq_len(terra::ncol(d)))
  dist <- abs(xy[cells, 1] - w / 2)
  v <- terra::values(d, mat = FALSE)[cells]
  c(chan = max(v[dist < 10], na.rm = TRUE), bank = v[which(dist >= 10)[which.min(dist[dist >= 10])]])
}

for (n in c(0.03, 0.1)) {
  # Reading... 10 m reference (Tier 3)
  cs <- file.path(t3_dir, "vcatch10", sprintf("r050_n%03d", round(n * 100)))
  dem10 <- file.path(t3_dir, "vcatch10", "dem.tif")
  ref10 <- list(depth = terra::rast(file.path(cs, "itzi", "depth.tif")),
                velocity = terra::rast(file.path(cs, "itzi", "velocity.tif")))
  runs <- rbind(data.frame(factor = "hmax", value = c(0.2, 0.5, 1, 2.5, 5)),
                data.frame(factor = "diffusion_coeff", value = c(0.8, 1.5, 3)),
                data.frame(factor = "walkers_per_cell", value = c(5, 10, 25, 50)),
                data.frame(factor = "resolution", value = c(5, 10, 20)))
  for (i in seq_len(nrow(runs))) {
    f <- runs$factor[i]; val <- runs$value[i]
    res <- if (f == "resolution") val else 10
    # Processing... terrain and reference at this resolution
    if (res == 10) {
      dem <- dem10; ref <- ref10
    } else {
      rd <- file.path(base, sprintf("dem_%02dm", res))
      dir.create(rd, showWarnings = FALSE)
      dem <- make_vcatchment(res, file.path(rd, "dem.tif"), file.path(rd, "n_unused.tif"))[["dem"]]
      lf_dir <- file.path(rd, sprintf("lisflood_n%03d", round(n * 100)))
      if (!file.exists(file.path(lf_dir, "depth.tif"))) {
        lf <- run_lisflood(dem, n, rain_mm, "S", 12 * 3600, lf_dir)
        terra::writeRaster(lf$depth, file.path(lf_dir, "depth.tif"), overwrite = TRUE)
        terra::writeRaster(lf$velocity, file.path(lf_dir, "velocity.tif"), overwrite = TRUE)
      }
      ref <- list(depth = terra::rast(file.path(lf_dir, "depth.tif")),
                  velocity = terra::rast(file.path(lf_dir, "velocity.tif")))
    }
    ncell <- terra::ncell(terra::rast(dem))
    od <- file.path(base, sprintf("n%03d_%s_%g", round(n * 100), f, val))
    sim <- run_flood(dem, rain_mm, od, manning = n, duration = 600, seed = 1,
                     hmax = if (f == "hmax") val else NULL,
                     diffusion_coeff = if (f == "diffusion_coeff") val else 1.5,
                     nwalkers = if (f == "walkers_per_cell") val * ncell else NULL)
    v <- terra::rast(file.path(od, "run_velocity_max.tif"))
    m <- compare_fields(sim$depth, v, ref$depth, ref$velocity)
    m1 <- m[m$threshold_m == 0.1, ]
    cb <- chan_bank(sim$depth); cr <- chan_bank(ref$depth)
    area <- ncell * res^2
    # Writing...
    append_csv(data.frame(manning = n, factor = f, value = val, res_m = res, steady = sim$steady,
                          q_over_rain = round(simwe_south_outflow(sim$disch, dem) / (rain_mm / 3.6e6 * area), 4),
                          csi_01 = round(m1$csi, 4), wet_test = m1$wet_test, wet_ref = m1$wet_ref,
                          depth_rel_bias = round(m1$depth_rel_bias, 4), vel_medad_ms = round(m1$vel_medad_ms, 4),
                          hazard_same = round(m1$hazard_same, 4), hazard_within1 = round(m1$hazard_within1, 4),
                          chan_m = round(cb[["chan"]], 4), chan_ref_m = round(cr[["chan"]], 4),
                          bank_m = round(cb[["bank"]], 4), bank_ref_m = round(cr[["bank"]], 4),
                          seconds = round(sim$seconds)), out)
    cat(sprintf("n %.2f %s %g: CSI %.3f Q/rain %.3f relbias %+.3f chan %.3f/%.3f bank %.3f/%.3f %ds\n", n, f, val,
                m1$csi, simwe_south_outflow(sim$disch, dem) / (rain_mm / 3.6e6 * area), m1$depth_rel_bias,
                cb[["chan"]], cr[["chan"]], cb[["bank"]], cr[["bank"]], round(sim$seconds)))
  }
}
