grid_polys <- function(values) {
  g <- sf::st_make_grid(sf::st_as_sfc(sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 3, ymax = 3),
                                                  crs = sf::st_crs(3035))), n = c(3, 3))
  sf::st_sf(v = values, geometry = g)
}

test_that("vector_zonal_stats gives area-weighted means, serial and parallel", {
  skip_if_not_installed("exactextractr")
  f <- make_raster(values = rep(c(1, 3), each = 300))
  p <- sf::read_sf(make_polygon(xmin = 4000000, xmax = 4003000, ymin = 3000000, ymax = 3002000))
  p <- rbind(p, p)
  out <- vector_zonal_stats(p, f, tempfile(fileext = ".gpkg"))
  expect_equal(out$Z, c(2, 2), tolerance = 1e-6)
  skip_on_os("windows")
  out2 <- vector_zonal_stats(p, f, tempfile(fileext = ".gpkg"), ncores = 2)
  expect_equal(out2$Z, out$Z)
})

test_that("vector_fix_geometry repairs a bow-tie polygon", {
  bow <- sf::st_sf(id = 1, geometry = sf::st_sfc(sf::st_polygon(list(rbind(
    c(0, 0), c(1, 1), c(1, 0), c(0, 1), c(0, 0)))), crs = 3035))
  f <- tempfile(fileext = ".gpkg")
  sf::write_sf(bow, f, quiet = TRUE)
  out <- suppressMessages(vector_fix_geometry(f))
  expect_true(all(sf::st_is_valid(sf::read_sf(out))))
})

test_that("vector_fill_missing fills from neighbours and stops on islands", {
  p <- grid_polys(c(1, 2, 3, 4, NA, 6, 7, 8, 9))
  out <- vector_fill_missing(p, "v", tempfile(fileext = ".gpkg"))
  expect_equal(out$v[5], 5)
  island <- rbind(p, sf::st_sf(v = NA, geometry = sf::st_sfc(sf::st_point(c(10, 10)), crs = 3035) |>
                                 sf::st_buffer(0.5)))
  expect_warning(vector_fill_missing(island, "v", tempfile(fileext = ".gpkg")), "no valued neighbour")
})

test_that("vector_ring returns the band around each polygon", {
  p <- grid_polys(1:9)[1, ]
  out <- vector_ring(p, 1, tempfile(fileext = ".gpkg"))
  r <- sf::read_sf(out)
  expect_equal(as.numeric(sf::st_area(r)), as.numeric(sf::st_area(sf::st_buffer(p, 1))) - 1,
               tolerance = 1e-6)
})

test_that("vector_reproject writes the requested format and CRS", {
  f <- make_polygon()
  out <- vector_reproject(f, "EPSG:4326", tempfile(fileext = ".shp"))
  expect_equal(sf::st_crs(sf::read_sf(out))$epsg, 4326L)
})

test_that("interpolation round-trips a linear field", {
  skip_if_not_installed("gstat")
  pts <- sf::st_as_sf(expand.grid(x = seq(4000050, 4002950, 100), y = seq(3000050, 3001950, 100)),
                      coords = c("x", "y"), crs = 3035)
  pts$z <- 1
  out <- interp_points_to_raster(pts, "z", tempfile(fileext = ".tif"), method = "idw")
  r <- terra::rast(out)
  expect_equal(dim(r)[1:2], c(20, 30))
  expect_true(all(abs(terra::values(r) - 1) < 1e-9))
  f <- make_raster()
  p2 <- interp_raster_to_points(f, pts[1:5, ], tempfile(fileext = ".gpkg"), method = "nearest")
  expect_equal(sf::read_sf(p2)$value, c(571, 572, 573, 574, 575))
})
