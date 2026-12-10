test_that("hazard_depth_velocity reproduces the legacy scalar rules", {
  legacy <- function(d, v) {
    if (any(is.na(d), is.na(v))) return(NA)
    H6 <- 0; if (d > 4 || v > 4) H6 <- 1; if (d * v > 4) H6 <- 1
    H5 <- H6; if (d > 2 || v > 2) H5 <- 1; if (d * v > 1) H5 <- 1
    H4 <- H5; if (d > 1.2) H4 <- 1; if (d * v > 0.6) H4 <- 1
    H3 <- H4; if (d > 0.5) H3 <- 1; if (d * v > 0.6) H3 <- 1
    H2 <- H3; if (d > 0.3) H2 <- 1; if (d * v > 0.3) H2 <- 1
    H1 <- H2; if (d > 0 || v > 0) H1 <- 1
    sum(H1, H2, H3, H4, H5, H6)
  }
  g <- expand.grid(d = c(0, seq(0.05, 5, 0.05), NA), v = c(0, seq(0.05, 5, 0.05)))
  expect_equal(hazard_depth_velocity(g$d, g$v), as.integer(mapply(legacy, g$d, g$v)))
})

test_that("hazard_depth_velocity works on rasters", {
  d <- terra::rast(nrows = 2, ncols = 2, vals = c(0, 0.4, 1, 5))
  v <- terra::rast(nrows = 2, ncols = 2, vals = 0.5)
  expect_equal(as.vector(terra::values(hazard_depth_velocity(d, v))), c(1, 2, 3, 6))
})

test_that("default SIMWE walker number counts valid DEM cells only", {
  r <- terra::rast(nrows = 10, ncols = 10, xmin = 0, xmax = 100, ymin = 0, ymax = 100, crs = "EPSG:3035")
  v <- rep(1, 100)
  v[1:60] <- NA
  terra::values(r) <- v
  expect_identical(rgeoproc:::.default_nwalkers(r), 25L * 40L)
  terra::values(r) <- 1
  expect_identical(rgeoproc:::.default_nwalkers(r), 2500L)
})
