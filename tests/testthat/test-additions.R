test_that("raster_rescale can preserve the total", {
  f <- make_raster()
  out <- raster_rescale(f, 3, tempfile(fileext = ".tif"), method = "average", normalised_sum = TRUE)
  expect_equal(terra::global(terra::rast(out), "sum", na.rm = TRUE)$sum, sum(1:600), tolerance = 1e-4)
})

test_that("vector_line_density measures length per cell", {
  l <- sf::st_sf(geometry = sf::st_sfc(sf::st_linestring(rbind(c(0, 50), c(300, 50))), crs = 3035))
  out <- vector_line_density(l, tempfile(fileext = ".tif"), res = 100)
  v <- as.vector(terra::values(terra::rast(out)))
  expect_equal(sum(v, na.rm = TRUE), 300, tolerance = 1e-6)
  out2 <- vector_line_density(l, tempfile(fileext = ".tif"), res = 100, density = TRUE, unit = "km")
  expect_equal(max(terra::values(terra::rast(out2)), na.rm = TRUE), 0.1 / 0.01, tolerance = 1e-6)
  expect_error(vector_line_density(l, tempfile(fileext = ".tif")), "ref")
})

test_that("nc_zonal_stats stacks several files and accepts labels", {
  skip_if_not_installed("exactextractr")
  f1 <- make_nc()
  f2 <- make_nc()
  df <- nc_zonal_stats(nc_poly(), c(f1, f2), tempfile(fileext = ".csv"), dates = paste0("m", 1:6))
  expect_equal(names(df)[-1], paste0("m", 1:6))
  expect_equal(unname(unlist(df[1, -1])), c(1, 2, 3, 1, 2, 3))
})

test_that("raster_from_wms builds a tiled GDAL WMS description", {
  x <- rgeoproc:::.wms_xml("https://example.org/wms?SERVICE=WMS", "a:b", c(-10, 30, 10, 50), c(200, 200),
                           "EPSG:4326", "1.3.0", "image/geotiff", "", 1, "Float32", 512,
                           list(TIME = "2020-01-01", SEASON = "S1"), "yxYX")
  expect_match(x, "<CRS>EPSG:4326</CRS>", fixed = TRUE)
  expect_match(x, "<BBoxOrder>yxYX</BBoxOrder>", fixed = TRUE)
  expect_match(x, "TIME=2020-01-01&amp;SEASON=S1", fixed = TRUE)
  expect_match(x, "<UpperLeftX>-10</UpperLeftX><UpperLeftY>50</UpperLeftY>", fixed = TRUE)
  expect_error(raster_from_wms("https://example.org/wms", "a", c(0, 0, 1, 1), tempfile()), "res")
})

test_that("raster_from_wms downloads from a live service", {
  skip_if_not(identical(Sys.getenv("RGEOPROC_NETWORK_TESTS"), "true"), "network tests disabled")
  out <- raster_from_wms(Sys.getenv("RGEOPROC_WMS_URL"), Sys.getenv("RGEOPROC_WMS_LAYER"),
                         c(10, 45, 11, 46), tempfile(fileext = ".tif"), res = 0.01,
                         format = "image/png", datatype = "Byte", bands = 3)
  expect_true(file.exists(out))
})
