# Tier 1a: uniform plane. Continuity (steady discharge = rain x contributing
# area) and Manning depth, as a function of strip width and diffusion_coeff.
source("validation/tier1_common.R")
rain_mm <- 60
rain <- rain_mm / 1000 / 3600
res <- 10; len <- 300; slope <- 0.02; n <- 0.05
out_csv <- "tier1_plane.csv"
unlink(file.path(res_dir, out_csv))
for (width in c(50, 100, 200, 400)) {
  dem <- make_plane(width, len, res, slope, file.path(work_dir, sprintf("plane_w%d.tif", width)))
  for (dc in c(0.8, 1.5, 3)) {
    ncell <- (width / res) * (len / res)
    r <- run_flood(dem, rain_mm, file.path(work_dir, sprintf("plane_w%d_dc%s", width, dc)),
                   manning = n, duration = 300, nwalkers = ncell * 200, diffusion_coeff = dc)
    q <- terra::as.matrix(r$disch, wide = TRUE)
    h <- terra::as.matrix(r$depth, wide = TRUE)
    nr <- nrow(q)
    row <- nr - 1                                   # one row above the outlet row
    L <- (row - 0.5) * res                          # upslope length to the row centre
    cont <- sum(q[row, ], na.rm = TRUE) / (rain * width * L)
    cont_out <- sum(q[nr, ], na.rm = TRUE) / (rain * width * (nr - 0.5) * res)
    inner <- if (ncol(q) > 4) 3:(ncol(q) - 2) else seq_len(ncol(q))
    rows <- 5:(nr - 2)
    qi <- q[rows, inner] / res
    man <- stats::median(h[rows, inner] / (qi * n / sqrt(slope))^0.6, na.rm = TRUE)
    append_csv(data.frame(width_m = width, diffusion_coeff = dc, steady = r$steady,
                          last_minute = r$last_minute, continuity_row = round(cont, 3),
                          continuity_outlet = round(cont_out, 3),
                          manning_ratio_median = round(man, 3), seconds = round(r$seconds, 1)), out_csv)
  }
}
print(utils::read.csv(file.path(res_dir, out_csv)))
