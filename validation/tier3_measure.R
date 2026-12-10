# Bounded measurement run on a real terrain: cost per model and approach to
# steady state, before sizing the full matrix. Usage:
#   Rscript validation/tier3_measure.R <terrain.tif> <sim_hours> <simwe_minutes>
source("validation/tier3_common.R")
a <- commandArgs(trailingOnly = TRUE)
dem <- a[1]; hours <- as.numeric(a[2]); simwe_min <- as.numeric(a[3])
rain_mm <- 50; n <- 0.03
case <- file.path(t3_dir, paste0("measure_", tools::file_path_sans_ext(basename(dem))))
dir.create(case, showWarnings = FALSE, recursive = TRUE)
r <- terra::rast(dem)
area <- sum(!is.na(terra::values(r, mat = FALSE))) * prod(terra::res(r))

lf <- run_lisflood(dem, n, rain_mm, "sinks", hours * 3600, file.path(case, "lisflood"), massint = 300)
m <- lf$mass
m$ratio <- m$Qout / (rain_mm / 1000 / 3600 * area)
cat("LISFLOOD-FP:", round(lf$seconds), "s wall\n")
print(m[seq(1, nrow(m), length.out = min(12, nrow(m))), c("Time", "Tstep", "Vol", "Qout", "ratio")])

it <- run_itzi(dem, n, rain_mm, "sinks", hours * 3600, file.path(case, "itzi"), record_s = 1800)
it$stats$ratio <- -it$stats$boundary_volume / it$stats$rainfall_volume
cat("Itzi:", round(it$seconds), "s wall\n")
print(it$stats[, c("simulation_time", "boundary_volume", "rainfall_volume", "domain_volume", "percent_error", "ratio")])

sim <- run_flood(dem, rain_mm, file.path(case, "simwe"), manning = n, duration = simwe_min, seed = 1)
cat("SIMWE:", round(sim$seconds), "s wall, steady =", sim$steady, ", last minute =", sim$last_minute, "\n")
