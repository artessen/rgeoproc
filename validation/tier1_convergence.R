# Tier 1d: convergence with grid size and walker number on a wide plane, and
# Monte Carlo spread across seeds.
source("validation/tier1_common.R")
out_csv <- "tier1_convergence.csv"
unlink(file.path(res_dir, out_csv))
rain_mm <- 60; rain <- rain_mm / 1000 / 3600; width <- 400; len <- 300; slope <- 0.02; n <- 0.05
metrics <- function(r, res) {
  q <- terra::as.matrix(r$disch, wide = TRUE)
  h <- r$depth
  nr <- nrow(q)
  cont <- sum(q[nr - 1, ], na.rm = TRUE) / (rain * width * (len - 1.5 * res))
  # depth at a fixed point: centre line, 50 m above the outlet
  h50 <- terra::extract(h, cbind(width / 2, 50))[[1]]
  c(continuity = cont, depth_50m = h50)
}
# Grid size at 200 walkers per cell
for (res in c(20, 10, 5)) {
  dem <- make_plane(width, len, res, slope, file.path(work_dir, sprintf("conv_plane_%dm.tif", res)))
  ncell <- (width / res) * (len / res)
  for (seed in 1:3) {
    r <- run_flood(dem, rain_mm, file.path(work_dir, sprintf("conv_res%d_s%d", res, seed)), manning = n,
                   duration = 300, nwalkers = ncell * 200, seed = seed)
    m <- metrics(r, res)
    append_csv(data.frame(experiment = "grid", res_m = res, walkers_per_cell = 200, seed = seed,
                          continuity = round(m[["continuity"]], 4), depth_50m = round(m[["depth_50m"]], 5),
                          seconds = round(r$seconds, 1)), out_csv)
  }
}
# Walker number at 10 m
res <- 10
dem <- file.path(work_dir, "conv_plane_10m.tif")
ncell <- (width / res) * (len / res)
for (wpc in c(25, 50, 100, 400)) {
  for (seed in 1:3) {
    r <- run_flood(dem, rain_mm, file.path(work_dir, sprintf("conv_w%d_s%d", wpc, seed)), manning = n,
                   duration = 300, nwalkers = ncell * wpc, seed = seed)
    m <- metrics(r, res)
    append_csv(data.frame(experiment = "walkers", res_m = res, walkers_per_cell = wpc, seed = seed,
                          continuity = round(m[["continuity"]], 4), depth_50m = round(m[["depth_50m"]], 5),
                          seconds = round(r$seconds, 1)), out_csv)
  }
}
print(utils::read.csv(file.path(res_dir, out_csv)))
