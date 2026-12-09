skip_if_no_grass <- function() {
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
  expect_gt(nrow(sf::read_sf(out[["catchments"]])), 0)
  expect_gt(nrow(sf::read_sf(out[["streams"]])), 0)
  catch <- sf::read_sf(out[["catchment_1"]])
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
