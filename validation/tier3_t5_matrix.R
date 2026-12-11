# Tier 3 on EA Test 5 (10 m valley DEM, NoData margin as sink), n 0.03, rain 20, 50 and
# 100 mm/h. Run as separate stages so the references and SIMWE can run side by side:
#   Rscript validation/tier3_t5_matrix.R refs               LISFLOOD-FP (cfl 0.5), then Itzi
#   Rscript validation/tier3_t5_matrix.R simwe <rain> <seed> one SIMWE run, 8 threads, for the reference
#                                                            duration (600 min had not converged at 20 mm/h,
#                                                            even outside the closed depressions)
#   Rscript validation/tier3_t5_matrix.R metrics            runs and metrics CSVs
# Reference durations stop at quasi-steady state and before the LISFLOOD-FP volume
# error grows (20 mm/h: 0.98 of rain from 24 h, error growing after about 30 h).
# Metrics are computed on all cells and with closed-depression cells excluded.
source("validation/tier3_common.R")

n <- 0.03
dur_ref <- c(`20` = 28, `50` = 18, `100` = 14) * 3600
base <- file.path(t3_dir, "t5_matrix")
dem <- file.path(t3_dir, "terrain", "ea_test5_10m.tif")
depr <- file.path(t3_dir, "terrain", "ea_test5_10m_depr.tif")
area <- terra::global(!is.na(terra::rast(dem)), "sum")[[1]] * 100
case_dir <- function(rain_mm) file.path(base, sprintf("r%03d", rain_mm))
args <- commandArgs(TRUE)

if (args[1] == "refs") {
  for (rain_mm in c(20, 50, 100)) {
    lf <- run_lisflood(dem, n, rain_mm, "sinks", dur_ref[[as.character(rain_mm)]],
                       file.path(case_dir(rain_mm), "lisflood"), massint = 600, extra = "cfl\t0.5")
    terra::writeRaster(lf$depth, file.path(case_dir(rain_mm), "lisflood", "depth.tif"), overwrite = TRUE)
    terra::writeRaster(lf$velocity, file.path(case_dir(rain_mm), "lisflood", "velocity.tif"), overwrite = TRUE)
    cat(sprintf("LISFLOOD-FP %d mm/h: %.0f s, outflow/rain %.3f\n", rain_mm, lf$seconds,
                steady_ratio_lisflood(lf$mass, rain_mm, area, 3600)))
  }
  for (rain_mm in c(20, 50, 100)) {
    it <- run_itzi(dem, n, rain_mm, "sinks", dur_ref[[as.character(rain_mm)]],
                   file.path(case_dir(rain_mm), "itzi"))
    cat(sprintf("Itzi %d mm/h: %.0f s\n", rain_mm, it$seconds))
  }
} else if (args[1] == "simwe") {
  rain_mm <- as.numeric(args[2]); seed <- as.integer(args[3])
  sim <- run_flood(dem, rain_mm, file.path(case_dir(rain_mm), sprintf("simwe_s%02d", seed)), manning = n,
                   duration = dur_ref[[as.character(rain_mm)]] / 60, seed = seed, ncores = 8)
  cat(sprintf("SIMWE %d mm/h seed %d: %.0f s, steady %s, last minute %s\n", rain_mm, seed, sim$seconds,
              sim$steady, sim$last_minute))
} else if (args[1] == "metrics") {
  out_runs <- "tier3_t5_runs.csv"; out_met <- "tier3_t5_metrics.csv"
  unlink(file.path(res_dir, c(out_runs, out_met)))
  ex <- terra::rast(depr)
  rd <- function(f) terra::mask(terra::rast(f), terra::rast(dem))
  for (rain_mm in c(20, 50, 100)) {
    cd <- case_dir(rain_mm)
    # Reading... references
    lf_mass <- utils::read.table(file.path(cd, "lisflood", "out", "res.mass"), header = TRUE)
    it_stats <- utils::read.csv(file.path(cd, "itzi", "it.csv"))
    refs <- list(
      lisflood = list(depth = rd(file.path(cd, "lisflood", "depth.tif")),
                      velocity = rd(file.path(cd, "lisflood", "velocity.tif"))),
      itzi = list(depth = rd(file.path(cd, "itzi", "depth.tif")),
                  velocity = rd(file.path(cd, "itzi", "velocity.tif"))))
    append_csv(data.frame(rain_mm = rain_mm, model = c("lisflood", "itzi"), seed = NA,
                          outflow_over_rain = round(c(steady_ratio_lisflood(lf_mass, rain_mm, area, 3600),
                                                      steady_ratio_itzi(it_stats, 4)), 4)), out_runs)
    for (excl in c(FALSE, TRUE)) {
      e <- if (excl) ex else NULL
      append_csv(cbind(rain_mm = rain_mm, seed = NA, test = "lisflood", ref = "itzi", depr_excluded = excl,
                       compare_fields(refs$lisflood$depth, refs$lisflood$velocity, refs$itzi$depth,
                                      refs$itzi$velocity, exclude = e)), out_met)
      for (sd in list.files(cd, pattern = "^simwe_s[0-9]+$", full.names = TRUE)) {
        seed <- as.integer(sub(".*_s", "", sd))
        d <- rd(file.path(sd, "run_depth_max.tif")); v <- rd(file.path(sd, "run_velocity_max.tif"))
        for (nm in names(refs)) {
          append_csv(cbind(rain_mm = rain_mm, seed = seed, test = "simwe", ref = nm, depr_excluded = excl,
                           compare_fields(d, v, refs[[nm]]$depth, refs[[nm]]$velocity, exclude = e)), out_met)
        }
      }
    }
  }
}
