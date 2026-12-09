# Tier 1b: tilted V-catchment (Di Giammarco et al., 1996). Steady outflow must
# equal rain x catchment area. SIMWE has open boundaries everywhere, whereas
# the benchmark closes all but the outlet, so the outflow is split into the
# channel outlet and the rest of the southern edge.
source("validation/tier1_common.R")
rain_mm <- 10.8
rain <- rain_mm / 1000 / 3600
area <- 1620 * 1000
out_csv <- "tier1_vcatchment.csv"
unlink(file.path(res_dir, out_csv))
for (res in c(20, 10)) {
  f <- make_vcatchment(res, file.path(work_dir, sprintf("vcatch_%dm.tif", res)),
                       file.path(work_dir, sprintf("vcatch_n_%dm.tif", res)))
  ncell <- (1620 / res) * (1000 / res)
  for (seed in 1:3) {
    r <- run_flood(f[["dem"]], rain_mm, file.path(work_dir, sprintf("vcatch_%dm_s%d", res, seed)),
                   manning = f[["man"]], duration = 600, nwalkers = ncell * 200, seed = seed)
    q <- terra::as.matrix(r$disch, wide = TRUE)
    nr <- nrow(q)
    xc <- terra::xFromCol(r$disch, seq_len(ncol(q)))
    chan <- abs(xc - 810) <= 10
    tot_row <- sum(q[nr - 1, ], na.rm = TRUE) / (rain * 1620 * (1000 - 1.5 * res))
    chan_out <- sum(q[nr, chan], na.rm = TRUE) / (rain * area)
    south_out <- sum(q[nr, ], na.rm = TRUE) / (rain * area)
    append_csv(data.frame(res_m = res, seed = seed, steady = r$steady, last_minute = r$last_minute,
                          outflow_south_edge = round(south_out, 3), outflow_channel = round(chan_out, 3),
                          continuity_row_above_outlet = round(tot_row, 3),
                          q_channel_m3s = round(sum(q[nr, chan], na.rm = TRUE), 3),
                          expected_m3s = round(rain * area, 3), seconds = round(r$seconds, 1)), out_csv)
  }
}
print(utils::read.csv(file.path(res_dir, out_csv)))
