# Shared helpers for the Tier 1 validation of hazard_pluvial_flood().
# Run scripts from the package root, e.g. Rscript validation/tier1_plane.R
suppressMessages(devtools::load_all(".", quiet = TRUE))
options(rgeoproc.threads = 2)

work_dir <- "/mnt/ssd2tb/rgeoproc/validation/tier1"   # large outputs (not in git)
res_dir <- "validation/results"                       # small summaries (in git)
dir.create(work_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(res_dir, showWarnings = FALSE, recursive = TRUE)

# Uniform plane draining towards row max (south), width x length metres.
make_plane <- function(width,
                       length,
                       res,
                       slope,
                       file) {
  r <- terra::rast(nrows = round(length / res), ncols = round(width / res), xmin = 0, xmax = width,
                   ymin = 0, ymax = length, crs = "EPSG:3035")
  terra::values(r) <- terra::xyFromCell(r, seq_len(terra::ncell(r)))[, 2] * slope
  terra::writeRaster(r, file, overwrite = TRUE)
  file
}

# Tilted V-catchment (Di Giammarco et al., 1996, as reproduced in
# doi:10.3390/w16111528 and doi:10.3390/land12030697): two 800 m x 1000 m
# planes with cross slope 0.05 draining to a 20 m channel, longitudinal slope
# 0.02 everywhere, outlet at the southern end of the channel.
make_vcatchment <- function(res,
                            dem_file,
                            man_file,
                            n_plane = 0.015,
                            n_channel = 0.15) {
  width <- 800 + 20 + 800
  r <- terra::rast(nrows = round(1000 / res), ncols = round(width / res), xmin = 0, xmax = width,
                   ymin = 0, ymax = 1000, crs = "EPSG:3035")
  xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  dist <- pmax(abs(xy[, 1] - width / 2) - 10, 0)      # distance from channel edge
  terra::values(r) <- 0.05 * dist + 0.02 * xy[, 2]
  terra::writeRaster(r, dem_file, overwrite = TRUE)
  man <- terra::rast(r)
  terra::values(man) <- ifelse(dist > 0, n_plane, n_channel)
  terra::writeRaster(man, man_file, overwrite = TRUE)
  invisible(c(dem = dem_file, man = man_file))
}

# Run the flood model and return the steady fields plus run metadata.
run_flood <- function(dem,
                      rain,
                      out_dir,
                      manning = 0.05,
                      duration = 600,
                      output_step = 1,
                      nwalkers = NULL,
                      diffusion_coeff = 1.5,
                      hmax = NULL,
                      seed = 1,
                      ncores = 1) {
  t0 <- Sys.time()
  out <- suppressWarnings(hazard_pluvial_flood(dem, rain = rain, duration = duration, out_dir = out_dir,
                                               prefix = "run", manning = manning,
                                               output_step = output_step, nwalkers = nwalkers,
                                               diffusion_coeff = diffusion_coeff, hmax = hmax,
                                               seed = seed, ncores = ncores, overwrite = TRUE))
  list(depth = terra::rast(out[["depth_max"]]), disch = terra::rast(out[["discharge_max"]]),
       steady = attr(out, "steady_state"), last_minute = attr(out, "last_minute"),
       seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}

append_csv <- function(df,
                       file) {
  f <- file.path(res_dir, file)
  utils::write.table(df, f, sep = ",", row.names = FALSE, col.names = !file.exists(f),
                     append = file.exists(f))
}
