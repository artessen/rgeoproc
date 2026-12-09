test_that("raster_return_levels recovers GEV quantiles and keeps cell order", {
  skip_if_not_installed("lmom")
  set.seed(42)
  n_years <- 60
  # 3 x 4 grid; each cell's location equals its cell number, so order errors show.
  mu <- 1:12
  vals <- mu + matrix(lmom::quagev(stats::runif(12 * n_years), c(0, 1, -0.1)), nrow = 12)
  r <- terra::rast(nrows = 3, ncols = 4, nlyrs = n_years, vals = vals, crs = "EPSG:3035",
                   xmin = 0, xmax = 4, ymin = 0, ymax = 3)
  r[[1]][5] <- NA
  d <- tempfile(); dir.create(d)
  out <- raster_return_levels(r, c(10, 100), d, prefix = "t", min_years = 20)
  diag <- terra::rast(out[["diagnostics"]])
  expect_equal(names(diag), c("location", "scale", "shape", "n", "status", "clamped"))
  loc <- as.vector(terra::values(diag$location))
  expect_equal(loc - mu, rep(0, 12), tolerance = 0.5)
  expect_true(all(as.vector(terra::values(diag$status)) == 0))
  expect_equal(as.vector(terra::values(diag$n))[5], n_years - 1)
  rl10 <- as.vector(terra::values(terra::rast(out[["RP10"]])))
  rl100 <- as.vector(terra::values(terra::rast(out[["RP100"]])))
  expect_true(all(rl100 > rl10))
  # true 100-year level of the shifted GEV(0, 1, k = -0.1)
  expect_equal(mean(rl100 - mu), lmom::quagev(0.99, c(0, 1, -0.1)), tolerance = 1)
})

test_that("raster_return_levels flags short, constant and bounded cells", {
  skip_if_not_installed("lmom")
  set.seed(1)
  v <- matrix(stats::rnorm(4 * 30, 50, 10), nrow = 4)
  v[2, ] <- 7                       # constant
  v[3, 1:15] <- NA                  # too short
  v[4, ] <- 95 + abs(stats::rnorm(30, 0, 5))
  r <- terra::rast(nrows = 2, ncols = 2, nlyrs = 30, vals = v)
  d <- tempfile(); dir.create(d)
  out <- raster_return_levels(r, 1000, d, prefix = "b", bounds = c(0, 100))
  diag <- terra::rast(out[["diagnostics"]])
  expect_equal(as.vector(terra::values(diag$status)), c(0, 2, 1, 0))
  expect_equal(as.vector(terra::values(diag$clamped))[4], 1)
  expect_lte(max(terra::values(terra::rast(out[["RP1000"]])), na.rm = TRUE), 100)
})

test_that("raster_return_levels MLE agrees with L-moments on a long record", {
  skip_if_not_installed("lmom")
  skip_if_not_installed("extRemes")
  set.seed(3)
  r <- terra::rast(nrows = 1, ncols = 1, nlyrs = 200, vals = lmom::quagev(stats::runif(200), c(10, 2, 0)))
  d <- tempfile(); dir.create(d)
  a <- terra::values(terra::rast(raster_return_levels(r, 50, d, prefix = "l")[["RP50"]]))
  b <- terra::values(terra::rast(raster_return_levels(r, 50, d, prefix = "m", method = "mle")[["RP50"]]))
  expect_equal(as.numeric(a), as.numeric(b), tolerance = 0.1)
})

test_that("nc_block_maxima takes annual maxima across files", {
  skip_if_not_installed("ncdf4")
  skip_if_not_installed("CFtime")
  mk <- function(days, vals) {
    f <- tempfile(fileext = ".nc")
    lon <- ncdf4::ncdim_def("lon", "degrees_east", c(0.5, 1.5))
    # 2 x 2 grid: GDAL cannot infer the cell size of a one-cell dimension.
    lat <- ncdf4::ncdim_def("lat", "degrees_north", c(0.5, 1.5))
    tim <- ncdf4::ncdim_def("time", "days since 2000-01-01", days, unlim = TRUE, calendar = "noleap")
    v <- ncdf4::ncvar_def("tx", "K", list(lon, lat, tim), missval = -9999)
    nc <- ncdf4::nc_create(f, v)
    ncdf4::ncvar_put(nc, v, array(rep(vals, each = 4), c(2, 2, length(days))))
    ncdf4::nc_close(nc)
    f
  }
  f1 <- mk(c(0, 100, 364), c(1, 5, 2))        # year 2000
  f2 <- mk(c(365, 500, 729), c(3, 9, 4))      # year 2001 (noleap)
  out <- nc_block_maxima(c(f1, f2), tempfile(fileext = ".tif"))
  r <- terra::rast(out)
  expect_equal(names(r), c("2000", "2001"))
  expect_equal(as.vector(terra::values(r)[1, ]), c(5, 9))
})

test_that("hazard_damage_wind follows the Emanuel sigmoid", {
  d <- hazard_damage_wind(c(20, 25.7, 74.7, 1000))
  expect_equal(d[1:3], c(0, 0, 0.5))
  expect_gt(d[4], 0.99)
  w <- terra::rast(nrows = 1, ncols = 2, vals = c(25.7, 74.7))
  e <- terra::rast(w, vals = c(100, 200))
  expect_equal(as.vector(terra::values(hazard_damage_wind(w, e))), c(0, 100))
  expect_error(hazard_damage_wind(w, terra::rast(nrows = 2, ncols = 2, vals = 1)), "grid")
})

test_that("risk_ead integrates the risk curve with explicit tails", {
  d <- terra::rast(nrows = 1, ncols = 1, nlyrs = 3, vals = c(100, 10, 50))  # unordered on purpose
  rp <- c(1000, 10, 100)
  # trapezoids: (10+50)/2*(0.1-0.01) + (50+100)/2*(0.01-0.001) = 2.7 + 0.675
  expect_equal(as.numeric(terra::values(risk_ead(d, rp))), 3.375)
  expect_equal(as.numeric(terra::values(risk_ead(d, rp, tail = "constant"))), 3.375 + 0.1)
  expect_equal(as.numeric(terra::values(risk_ead(d, rp, p_zero = 0.5))), 3.375 + 10 / 2 * 0.4)
  expect_error(risk_ead(d, rp, p_zero = 0.05), "p_zero")
})
