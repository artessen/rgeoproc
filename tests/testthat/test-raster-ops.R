test_that("raster_clip bbox mode stays on the input grid", {
  f <- make_raster()
  p <- make_polygon(xmin = 4000550, xmax = 4001450, ymin = 3000520, ymax = 3001180)
  out <- raster_clip(f, p, tempfile(fileext = ".tif"))
  r <- terra::rast(out)
  expect_equal(terra::res(r), c(100, 100))
  expect_equal(as.vector(terra::ext(r)), c(xmin = 4000500, xmax = 4001500, ymin = 3000500, ymax = 3001200))
  # values are taken without resampling
  expect_true(all(terra::values(r) %in% 1:600))
})

test_that("raster_clip cutline mode masks outside a polygon", {
  f <- make_raster()
  tri <- sf::st_sf(geometry = sf::st_sfc(sf::st_polygon(list(rbind(
    c(4000000, 3000000), c(4002000, 3000000), c(4000000, 3002000), c(4000000, 3000000)))), crs = 3035))
  out <- raster_clip(f, tri, tempfile(fileext = ".tif"), crop_to_cutline = TRUE)
  v <- terra::values(terra::rast(out))
  expect_true(any(is.na(v)))
  expect_true(any(!is.na(v)))
})

test_that("raster_clip reprojects polygons to the raster CRS", {
  f <- make_raster()
  p <- sf::st_transform(sf::read_sf(make_polygon()), 4326)
  out <- raster_clip(f, p, tempfile(fileext = ".tif"))
  expect_true(file.exists(out))
})

test_that("nodata conversions round-trip", {
  f <- make_raster(values = rep(c(0, 5), 300))
  a <- raster_value_to_nodata(f, tempfile(fileext = ".tif"), value = 0)
  expect_equal(sum(is.na(terra::values(terra::rast(a)))), 300)
  b <- raster_nodata_to_value(a, tempfile(fileext = ".tif"), value = -1)
  vb <- terra::values(terra::rast(b))
  expect_equal(sum(vb == -1), 300)
  expect_false(anyNA(vb))
})

test_that("raster_mask_binary handles zero-valued data cells", {
  f <- make_raster(values = rep(c(0, 5), 300), na_cells = 1:10)
  out <- raster_mask_binary(f, tempfile(fileext = ".tif"), null_as_zero = TRUE, as_polygon = TRUE)
  v <- terra::values(terra::rast(out))
  expect_equal(sum(v == 0), 10)
  expect_equal(sum(v == 1), 590)
  expect_true(file.exists(sub("\\.tif$", ".gpkg", out)))
})

test_that("raster_polygonize separates disconnected regions", {
  v <- rep(0, 600); v[c(1, 600)] <- 1
  f <- make_raster(values = v)
  out <- raster_polygonize(f, tempfile(fileext = ".gpkg"))
  p <- sf::read_sf(out)
  expect_equal(sum(p$DN == 1), 2)
})

test_that("raster_calc applies operator under condition and inside polygons", {
  f <- make_raster()
  out <- raster_calc(f, tempfile(fileext = ".tif"), operator = "*", value = 10,
                     condition = "<=", threshold = 5)
  v <- as.vector(terra::values(terra::rast(out)))
  expect_equal(v[1:6], c(10, 20, 30, 40, 50, 6))
  out2 <- raster_calc(f, tempfile(fileext = ".tif"), value = -1, polygons = make_polygon())
  v2 <- as.vector(terra::values(terra::rast(out2)))
  expect_equal(v2[1], 1)
  expect_true(any(v2 == -1))
})

test_that("raster_overlay gives priority to the first raster", {
  a <- make_raster(values = c(rep(NA, 300), rep(1, 300)))
  b <- make_raster(values = rep(2, 600))
  out <- raster_overlay(c(a, b), tempfile(fileext = ".tif"))
  v <- as.vector(terra::values(terra::rast(out)))
  expect_equal(unique(v[1:300]), 2)
  expect_equal(unique(v[301:600]), 1)
})

test_that("raster_reclassify reads a 3-column CSV", {
  f <- make_raster()
  rcl <- tempfile(fileext = ".csv")
  writeLines(c("0,300,1", "300,1000,2"), rcl)
  out <- raster_reclassify(f, tempfile(fileext = ".tif"), rcl)
  expect_setequal(unique(as.vector(terra::values(terra::rast(out)))), c(1, 2))
})

test_that("raster_rasterize burns constants and attributes on the ref grid", {
  f <- make_raster()
  p <- sf::read_sf(make_polygon())
  p$val <- 7
  out <- raster_rasterize(p, f, tempfile(fileext = ".tif"), burn = "val")
  r <- terra::rast(out)
  expect_true(terra::compareGeom(r, terra::rast(f)))
  expect_setequal(stats::na.omit(unique(as.vector(terra::values(r)))), 7)
  expect_error(raster_rasterize(p, f, tempfile(fileext = ".tif"), burn = "nope"), "not found")
})

test_that("raster_fill_gaps fills holes and keeps valid cells", {
  f <- make_raster(values = rep(5, 600), na_cells = c(95, 96, 125, 126))
  for (m in c("wmean", "mean", "median", "mode")) {
    out <- raster_fill_gaps(f, tempfile(fileext = ".tif"), method = m, distance = 2, step = 1)
    v <- terra::values(terra::rast(out))
    expect_false(anyNA(v), info = m)
    expect_true(all(abs(v - 5) < 1e-6), info = m)
  }
})

test_that("raster_tiles covers the whole raster", {
  f <- make_raster()
  d <- tempfile(); dir.create(d)
  tiles <- raster_tiles(f, 3, 2, out_dir = d, grid = TRUE)
  expect_length(tiles, 6)
  expect_equal(sum(vapply(tiles, function(t) terra::ncell(terra::rast(t)), numeric(1))), 600)
  expect_equal(nrow(sf::read_sf(list.files(d, "gpkg$", full.names = TRUE))), 6)
})

test_that("raster_centroids and raster_grid write one feature per cell", {
  f <- make_raster(nrows = 4, ncols = 5)
  expect_equal(nrow(sf::read_sf(raster_centroids(f, tempfile(fileext = ".gpkg")))), 20)
  expect_equal(nrow(sf::read_sf(raster_grid(f, tempfile(fileext = ".gpkg")))), 20)
})
