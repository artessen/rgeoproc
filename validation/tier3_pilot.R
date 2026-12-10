# Tier 3 pilot: V-catchment at 10 m, uniform n = 0.03, 50 mm/h, outlet on the
# southern edge. Checks that the three-model pipeline works end to end before
# the full design matrix is run.
source("validation/tier3_common.R")

res <- 10
rain_mm <- 50
n <- 0.03
dur_ref <- 4 * 3600
case <- file.path(t3_dir, "pilot_vcatch10_r50_n003")
dir.create(case, showWarnings = FALSE, recursive = TRUE)

# Reading...
f <- make_vcatchment(res, file.path(case, "dem.tif"), file.path(case, "n_unused.tif"))
dem <- f[["dem"]]
r <- terra::rast(dem)
area <- terra::ncell(r) * res^2

# Processing...
sim <- run_flood(dem, rain_mm, file.path(case, "simwe"), manning = n, duration = 600, seed = 1)
sim$velocity <- terra::rast(file.path(case, "simwe", "run_velocity_max.tif"))
cat("SIMWE done:", round(sim$seconds), "s, steady =", sim$steady, "\n")
it <- run_itzi(dem, n, rain_mm, "S", dur_ref, file.path(case, "itzi"))
cat("Itzi done:", round(it$seconds), "s, outflow/rain =", round(steady_ratio_itzi(it$stats), 4), "\n")
lf <- run_lisflood(dem, n, rain_mm, "S", dur_ref, file.path(case, "lisflood"))
cat("LISFLOOD-FP done:", round(lf$seconds), "s, outflow/rain =",
    round(steady_ratio_lisflood(lf$mass, rain_mm, area), 4), "\n")

rain_ms <- rain_mm / 1000 / 3600
simwe_out <- simwe_south_outflow(sim$disch, dem) / (rain_ms * area)

cmp <- rbind(cbind(test = "simwe", ref = "itzi", compare_fields(sim$depth, sim$velocity, it$depth, it$velocity)),
             cbind(test = "simwe", ref = "lisflood", compare_fields(sim$depth, sim$velocity, lf$depth, lf$velocity)),
             cbind(test = "lisflood", ref = "itzi", compare_fields(lf$depth, lf$velocity, it$depth, it$velocity)))
num <- vapply(cmp, is.numeric, logical(1))
cmp[num] <- lapply(cmp[num], round, 3)

# Writing...
runs <- data.frame(model = c("simwe", "itzi", "lisflood"),
                   outflow_over_rain = round(c(simwe_out, steady_ratio_itzi(it$stats),
                                               steady_ratio_lisflood(lf$mass, rain_mm, area)), 4),
                   max_depth_m = round(c(terra::global(sim$depth, "max", na.rm = TRUE)[[1]],
                                         terra::global(it$depth, "max", na.rm = TRUE)[[1]],
                                         terra::global(lf$depth, "max", na.rm = TRUE)[[1]]), 3),
                   mass_error = c(NA, utils::tail(it$stats$percent_error, 1),
                                  sprintf("%.4f%%", 100 * utils::tail(lf$mass$Verror, 1) /
                                            max(utils::tail(lf$mass$Vol, 1), 1))),
                   seconds = round(c(sim$seconds, it$seconds, lf$seconds)))
unlink(file.path(res_dir, c("tier3_pilot_runs.csv", "tier3_pilot_metrics.csv")))
append_csv(runs, "tier3_pilot_runs.csv")
append_csv(cmp, "tier3_pilot_metrics.csv")
print(runs)
print(cmp)
