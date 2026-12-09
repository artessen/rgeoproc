test_that("raster_compress keeps values and refuses to overwrite", {
  f <- make_raster()
  out <- tempfile(fileext = ".tif")
  raster_compress(f, out)
  expect_equal(terra::values(terra::rast(out)), terra::values(terra::rast(f)))
  expect_error(raster_compress(f, out), "already exists")
  expect_no_error(raster_compress(f, out, overwrite = TRUE))
})

test_that("raster_assign_crs changes CRS but not values", {
  f <- make_raster()
  raster_assign_crs(f, "EPSG:32632")
  r <- terra::rast(f)
  expect_true(grepl("32632", terra::crs(r, describe = TRUE)$code))
  expect_equal(as.vector(terra::values(r)), as.numeric(1:600))
})

test_that("raster_reproject honours method and normalised_sum", {
  f <- make_raster()
  out <- tempfile(fileext = ".tif")
  raster_reproject(f, "EPSG:4326", out, method = "bilinear", normalised_sum = TRUE)
  r <- terra::rast(out)
  expect_true(terra::is.lonlat(r))
  expect_equal(terra::global(r, "sum", na.rm = TRUE)$sum, sum(1:600), tolerance = 1e-4)
})

test_that("raster_align matches the reference grid", {
  ref <- make_raster(nrows = 10, ncols = 15)
  r <- terra::rast(nrows = 40, ncols = 60, xmin = 4e6, xmax = 4e6 + 3000,
                   ymin = 3e6, ymax = 3e6 + 2000, crs = "EPSG:3035", vals = 1)
  f <- tempfile(fileext = ".tif")
  terra::writeRaster(r, f)
  out <- raster_align(f, ref, method = "average")
  expect_true(terra::compareGeom(terra::rast(out), terra::rast(ref)))
  expect_true(all(terra::values(terra::rast(out)) == 1))
})

test_that("raster_rescale halves rows and columns for scale = 2", {
  f <- make_raster()
  out <- raster_rescale(f, 2, method = "average")
  r <- terra::rast(out)
  expect_equal(dim(r)[1:2], c(10, 15))
  expect_equal(as.vector(terra::ext(r)), as.vector(terra::ext(terra::rast(f))))
})

test_that("raster_mosaic joins adjacent rasters", {
  a <- make_raster(ncols = 10)
  r <- terra::rast(a)
  b <- tempfile(fileext = ".tif")
  terra::writeRaster(terra::shift(r, dx = 1000), b)
  out <- raster_mosaic(c(a, b), tempfile(fileext = ".tif"))
  expect_equal(terra::ncol(terra::rast(out)), 20)
})

test_that("raster_to_xyz writes a CSV with header", {
  f <- make_raster(nrows = 2, ncols = 3)
  out <- raster_to_xyz(f, tempfile(fileext = ".csv"))
  d <- utils::read.csv(out)
  expect_equal(nrow(d), 6)
  expect_equal(d[[3]], as.numeric(1:6))
})
