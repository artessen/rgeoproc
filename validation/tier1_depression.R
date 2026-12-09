# Tier 1c: closed depression on a plane. At steady state a closed pit should
# be full to its spill level, i.e. ponded depth equal to the fill depth given
# by raster_depressions(). Tested at increasing run lengths.
source("validation/tier1_common.R")
out_csv <- "tier1_depression.csv"
unlink(file.path(res_dir, out_csv))
res <- 10
dem <- make_plane(300, 300, res, 0.02, file.path(work_dir, "pit_plane.tif"))
r <- terra::rast(dem)
pit <- terra::cellFromRowColCombine(r, 13:17, 13:17)
r[pit] <- r[pit] - 1
dem_pit <- file.path(work_dir, "pit.tif")
terra::writeRaster(r, dem_pit, overwrite = TRUE)
fill <- terra::rast(raster_depressions(dem_pit, file.path(work_dir, "pit_fill.tif"), overwrite = TRUE))
fill_mean <- mean(fill[pit][, 1])
for (dur in c(30, 120, 480)) {
  run <- run_flood(dem_pit, 60, file.path(work_dir, sprintf("pit_d%d", dur)), manning = 0.05,
                   duration = dur, nwalkers = 900 * 200)
  d <- run$depth[pit][, 1]
  append_csv(data.frame(duration_min = dur, steady = run$steady, last_minute = run$last_minute,
                        pit_depth_mean = round(mean(d), 3), pit_depth_max = round(max(d), 3),
                        fill_depth_mean = round(fill_mean, 3),
                        ratio_to_fill = round(mean(d) / fill_mean, 3), seconds = round(run$seconds, 1)), out_csv)
}
print(utils::read.csv(file.path(res_dir, out_csv)))
