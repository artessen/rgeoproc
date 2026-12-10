# Tier 3 on the V-catchment (10 m): 3 rain rates x 2 uniform roughness values,
# SIMWE with 10 seeds, Itzi and LISFLOOD-FP once each (deterministic), outlet on
# the southern edge. Writes validation/results/tier3_vcatchment_{runs,metrics}.csv
source("validation/tier3_common.R")

res <- 10
rains <- c(20, 50, 100)
mannings <- c(0.03, 0.1)
seeds <- 1:10
dur_ref <- 12 * 3600   # 20 mm/h with n 0.1 needs about 3x the pilot equilibrium time
base <- file.path(t3_dir, "vcatch10")
dir.create(base, showWarnings = FALSE, recursive = TRUE)
f <- make_vcatchment(res, file.path(base, "dem.tif"), file.path(base, "n_unused.tif"))
dem <- f[["dem"]]
area <- terra::ncell(terra::rast(dem)) * res^2
out_runs <- "tier3_vcatchment_runs.csv"
out_met <- "tier3_vcatchment_metrics.csv"
unlink(file.path(res_dir, c(out_runs, out_met)))

for (rain_mm in rains) {
  for (n in mannings) {
    case <- file.path(base, sprintf("r%03d_n%03d", rain_mm, round(n * 100)))
    rain_ms <- rain_mm / 1000 / 3600
    # Processing... references
    it <- run_itzi(dem, n, rain_mm, "S", dur_ref, file.path(case, "itzi"))
    lf <- run_lisflood(dem, n, rain_mm, "S", dur_ref, file.path(case, "lisflood"))
    refs <- list(itzi = it, lisflood = lf)
    append_csv(data.frame(rain_mm = rain_mm, manning = n, model = c("itzi", "lisflood"), seed = NA,
                          outflow_over_rain = round(c(steady_ratio_itzi(it$stats),
                                                      steady_ratio_lisflood(lf$mass, rain_mm, area)), 4),
                          steady = NA, seconds = round(c(it$seconds, lf$seconds))), out_runs)
    append_csv(cbind(rain_mm = rain_mm, manning = n, seed = NA, test = "lisflood", ref = "itzi",
                     compare_fields(lf$depth, lf$velocity, it$depth, it$velocity)), out_met)
    # Processing... SIMWE ensemble
    for (seed in seeds) {
      sim <- run_flood(dem, rain_mm, file.path(case, sprintf("simwe_s%02d", seed)), manning = n,
                       duration = 600, seed = seed)
      vel <- terra::rast(file.path(case, sprintf("simwe_s%02d", seed), "run_velocity_max.tif"))
      append_csv(data.frame(rain_mm = rain_mm, manning = n, model = "simwe", seed = seed,
                            outflow_over_rain = round(simwe_south_outflow(sim$disch, dem) / (rain_ms * area), 4),
                            steady = sim$steady, seconds = round(sim$seconds)), out_runs)
      for (nm in names(refs)) {
        append_csv(cbind(rain_mm = rain_mm, manning = n, seed = seed, test = "simwe", ref = nm,
                         compare_fields(sim$depth, vel, refs[[nm]]$depth, refs[[nm]]$velocity)), out_met)
      }
    }
    cat(sprintf("done rain %d mm/h, n %.2f\n", rain_mm, n))
  }
}
