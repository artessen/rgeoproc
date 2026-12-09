skip_if_no_grass <- function() {
  skip_on_cran()
  skip_if_not_installed("rgrass")
  skip_if_not(has_cmd("grass"), "GRASS GIS not installed")
}

test_that("raster_watershed delineates catchments and streams", {
  skip_if_no_grass()
  # A V-shaped valley draining south: two hillslopes and one channel.
  r <- terra::rast(nrows = 60, ncols = 60, xmin = 0, xmax = 6000, ymin = 0, ymax = 6000, crs = "EPSG:3035")
  xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  terra::values(r) <- abs(xy[, 1] - 3050) * 0.05 + xy[, 2] * 0.01
  dem <- tempfile(fileext = ".tif")
  terra::writeRaster(r, dem)
  outlet <- sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(3050, 1050)), crs = 3035))
  d <- tempfile(); dir.create(d)
  out <- raster_watershed(dem, out_dir = d, points = outlet, threshold = 50)
  expect_true(all(file.exists(out)))
  expect_gt(nrow(read_vec(out[["catchments"]])), 0)
  expect_gt(nrow(read_vec(out[["streams"]])), 0)
  catch <- read_vec(out[["catchment_1"]])
  expect_equal(sf::st_crs(catch)$epsg, 3035L)
  # Everything upstream of the outlet row drains to it: about 50 x 60 cells of 1 ha.
  expect_gt(as.numeric(sum(sf::st_area(catch))), 2e7)
})

test_that("raster_from_contours interpolates a plane on the ref grid", {
  skip_if_no_grass()
  lines <- lapply(seq(0, 2000, 200), function(y) sf::st_linestring(rbind(c(0, y), c(3000, y))))
  cl <- sf::st_sf(elev = seq(0, 2000, 200) / 10, geometry = sf::st_sfc(lines, crs = 3035))
  f <- tempfile(fileext = ".gpkg")
  sf::write_sf(cl, f, quiet = TRUE)
  ref <- terra::rast(nrows = 20, ncols = 30, xmin = 0, xmax = 3000, ymin = 0, ymax = 2000, crs = "EPSG:3035")
  terra::values(ref) <- 0
  rf <- tempfile(fileext = ".tif")
  terra::writeRaster(ref, rf)
  out <- raster_from_contours(f, "elev", tempfile(fileext = ".tif"), ref = rf)
  r <- terra::rast(out)
  expect_true(terra::compareGeom(r, terra::rast(rf)))
  # elevation = y / 10: check the centre cell
  expect_equal(terra::extract(r, cbind(1500, 1050))[[1]], 105, tolerance = 2)
})

test_that("soil_green_ampt assigns class parameters", {
  skip_if_not_installed("soiltexture")
  # Pure sand and a loam (40 sand, 40 silt, 20 clay) cell
  clay <- make_raster(nrows = 1, ncols = 2, values = c(2, 20))
  sand <- make_raster(nrows = 1, ncols = 2, values = c(95, 40))
  silt <- make_raster(nrows = 1, ncols = 2, values = c(3, 40))
  outs <- soil_green_ampt(clay, sand, silt, file.path(tempdir(), "ga"), overwrite = TRUE)
  k <- as.vector(terra::values(terra::rast(outs[1])))
  expect_equal(k, c(11.78, 0.34), tolerance = 1e-6)
  # Pure silt takes the silt loam values
  outs2 <- soil_green_ampt(make_raster(nrows = 1, ncols = 1, values = 5),
                           make_raster(nrows = 1, ncols = 1, values = 5),
                           make_raster(nrows = 1, ncols = 1, values = 90),
                           file.path(tempdir(), "gs"), overwrite = TRUE)
  got <- vapply(outs2, function(o) terra::values(terra::rast(o))[1], numeric(1))
  expect_equal(unname(got), c(0.65, 16.68, 0.486), tolerance = 1e-6)
  expect_error(soil_green_ampt(make_raster(values = rep(0.2, 600)), make_raster(values = rep(0.4, 600)),
                               make_raster(values = rep(0.4, 600)), file.path(tempdir(), "gb")),
               "fractions")
})

test_that("raster_depressions measures a known closed depression", {
  skip_if_no_grass()
  r <- terra::rast(nrows = 30, ncols = 30, xmin = 0, xmax = 300, ymin = 0, ymax = 300, crs = "EPSG:3035", vals = 10)
  r[terra::cellFromRowColCombine(r, 13:17, 13:17)] <- 9    # 5 x 5 pit, 1 m deep
  dem <- tempfile(fileext = ".tif")
  terra::writeRaster(r, dem)
  res <- raster_depressions(dem, tempfile(fileext = ".tif"), volume = TRUE)
  expect_equal(res$volume_m3, 25 * 100 * 1, tolerance = 1e-6)
  expect_equal(res$area_m2, 25 * 100)
})

test_that("hazard_pluvial_flood reaches a Manning-consistent steady state", {
  skip_if_no_grass()
  # Uniform plane, 100 m wide x 300 m long, slope 0.02 draining south
  r <- terra::rast(nrows = 30, ncols = 10, xmin = 0, xmax = 100, ymin = 0, ymax = 300, crs = "EPSG:3035")
  terra::values(r) <- terra::xyFromCell(r, seq_len(terra::ncell(r)))[, 2] * 0.02
  dem <- tempfile(fileext = ".tif")
  terra::writeRaster(r, dem)
  out <- hazard_pluvial_flood(dem, rain = 60, duration = 240, out_dir = tempfile(), prefix = "p",
                              manning = 0.05, output_step = 2, nwalkers = 600000, seed = 1)
  expect_true(attr(out, "steady_state"))
  q <- terra::rast(out[["discharge_max"]])
  h <- terra::rast(out[["depth_max"]])
  # Second-last row (centre 15 m above the outlet), interior columns only
  cells <- terra::cellFromRowColCombine(q, 29, 3:8)
  q29 <- mean(q[cells][, 1])
  h29 <- mean(h[cells][, 1])
  rain <- 60 / 1000 / 3600
  expect_equal(q29, rain * 285 * 10, tolerance = 0.25)                 # continuity
  expect_equal(h29, (q29 / 10 * 0.05 / sqrt(0.02))^0.6, tolerance = 0.03)  # Manning
})

test_that("hazard_pluvial_flood is reproducible and handles zero runoff", {
  skip_if_no_grass()
  r <- terra::rast(nrows = 30, ncols = 30, xmin = 0, xmax = 300, ymin = 0, ymax = 300, crs = "EPSG:3035")
  xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  terra::values(r) <- xy[, 2] * 0.02 + abs(xy[, 1] - 150) * 0.01   # valley draining south
  dem <- tempfile(fileext = ".tif")
  terra::writeRaster(r, dem)
  run <- function(d) {
    hazard_pluvial_flood(dem, rain = 100, duration = 60, out_dir = d, prefix = "t",
                         output_step = 5, nwalkers = 20000, save_series = TRUE, seed = 7)
  }
  out1 <- run(tempfile())
  out2 <- run(tempfile())
  expect_true(all(file.exists(out1)))
  dmax <- terra::rast(out1[["depth_max"]])
  expect_gt(terra::global(dmax, "max", na.rm = TRUE)[[1]], 0)
  expect_gte(terra::global(terra::rast(out1[["velocity_max"]]), "min", na.rm = TRUE)[[1]], 0)
  expect_equal(terra::values(dmax), terra::values(terra::rast(out2[["depth_max"]])))
  expect_warning(out3 <- hazard_pluvial_flood(dem, rain = 50, duration = 10, out_dir = tempfile(), prefix = "i",
                                              infiltration = 50, output_step = 5, nwalkers = 5000),
                 "no runoff")
  expect_equal(terra::global(terra::rast(out3[["depth_max"]]), "max", na.rm = TRUE)[[1]], 0)
})

test_that("hazard_pluvial_flood warns when steady state is not reached", {
  skip_if_no_grass()
  r <- terra::rast(nrows = 40, ncols = 10, xmin = 0, xmax = 100, ymin = 0, ymax = 400, crs = "EPSG:3035")
  terra::values(r) <- terra::xyFromCell(r, seq_len(terra::ncell(r)))[, 2] * 0.001
  dem <- tempfile(fileext = ".tif")
  terra::writeRaster(r, dem)
  # Slow flow (slope 0.001, n = 0.2) over 400 m takes far longer than 30 SIMWE minutes
  expect_warning(out <- hazard_pluvial_flood(dem, rain = 50, duration = 30, out_dir = tempfile(),
                                             output_step = 5, nwalkers = 5000, manning = 0.2),
                 "steady state is not confirmed")
  expect_false(attr(out, "steady_state"))
})
