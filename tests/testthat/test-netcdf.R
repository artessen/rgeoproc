make_nc <- function(path = tempfile(fileext = ".nc"),
                    calendar = "standard") {
  skip_if_not_installed("ncdf4")
  lon <- ncdf4::ncdim_def("lon", "degrees_east", seq(0.5, 9.5, 1))
  lat <- ncdf4::ncdim_def("lat", "degrees_north", seq(40.5, 44.5, 1))
  tim <- ncdf4::ncdim_def("time", "days since 2000-01-01 00:00:00", c(0, 31, 59), unlim = TRUE,
                          calendar = calendar)
  v <- ncdf4::ncvar_def("pr", "mm", list(lon, lat, tim), missval = -9999, longname = "precipitation")
  nc <- ncdf4::nc_create(path, v)
  ncdf4::ncvar_put(nc, v, array(rep(1:3, each = 50), c(10, 5, 3)))
  ncdf4::nc_close(nc)
  path
}

nc_poly <- function() {
  sf::st_sf(id = 1, geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 2, xmax = 5, ymin = 41, ymax = 43),
                                                         crs = sf::st_crs(4326))))
}

test_that("nc_time decodes standard and 360-day calendars", {
  skip_if_not_installed("CFtime")
  expect_equal(substr(nc_time(make_nc()), 1, 10), c("2000-01-01", "2000-02-01", "2000-02-29"))
  expect_equal(substr(nc_time(make_nc(calendar = "360_day")), 1, 10),
               c("2000-01-01", "2000-02-02", "2000-02-30"))
})

test_that("nc_clip crops to the polygon", {
  f <- make_nc()
  out <- nc_clip(f, nc_poly(), tempfile(fileext = ".nc"))
  r <- terra::rast(out)
  expect_equal(dim(r), c(2, 3, 3))
})

test_that("nc_zonal_stats returns one column per time step", {
  skip_if_not_installed("exactextractr")
  df <- nc_zonal_stats(nc_poly(), make_nc(), tempfile(fileext = ".csv"))
  expect_equal(unname(unlist(df[1, -1])), c(1, 2, 3))
})

test_that("nc_zonal_stats_cdo computes field means", {
  skip_if_not(has_cmd("cdo"))
  df <- nc_zonal_stats_cdo(nc_poly(), make_nc(), tempfile(fileext = ".csv"))
  expect_equal(df$pr, c(1, 2, 3))
})

test_that("nc_aggregate_time aggregates within a date window", {
  skip_if_not_installed("CFtime")
  d <- tempfile(); dir.create(d)
  out <- nc_aggregate_time(make_nc(), fun = "max", start = "2000-01-15", out_dir = d)
  expect_true(all(terra::values(terra::rast(out)) == 3))
  out2 <- nc_aggregate_time(make_nc(), fun = "quantile", probs = 0.5, out_dir = d)
  expect_true(all(terra::values(terra::rast(out2)) == 2))
})

test_that("nc_stations_to_grid averages stations per cell", {
  skip_if_not_installed("ncdf4")
  st <- ncdf4::ncdim_def("stations", "", 1:4, create_dimvar = FALSE)
  tim <- ncdf4::ncdim_def("time", "days since 2000-01-01", 0:1, unlim = TRUE)
  vx <- ncdf4::ncvar_def("station_x_coordinate", "degrees_east", st)
  vy <- ncdf4::ncvar_def("station_y_coordinate", "degrees_north", st)
  vz <- ncdf4::ncvar_def("wl", "m", list(st, tim), missval = -9999)
  f <- tempfile(fileext = ".nc")
  nc <- ncdf4::nc_create(f, list(vz, vx, vy))
  ncdf4::ncvar_put(nc, vx, c(0.1, 0.2, 9.9, 9.8))
  ncdf4::ncvar_put(nc, vy, c(0.1, 0.2, 9.9, 9.8))
  ncdf4::ncvar_put(nc, vz, matrix(c(1, 3, 10, 10, 2, 4, 20, 20), 4))
  ncdf4::nc_close(nc)
  out <- nc_stations_to_grid(f, nrows = 2, ncols = 2, out_dir = tempdir(), overwrite = TRUE)
  r <- terra::rast(out)
  expect_equal(terra::nlyr(r), 2)
  expect_equal(sort(stats::na.omit(as.vector(terra::values(r[[1]])))), c(2, 10))
})

test_that("griddata_to_nc writes a CF file", {
  skip_if_not_installed("ncdf4")
  g <- list(Data = array(1:24, c(2, 3, 4)), xyCoords = list(x = 1:4, y = 1:3),
            Dates = list(start = paste0("2000-01-0", 1:2, " 00:00:00 GMT"),
                         end = paste0("2000-01-0", 2:3, " 00:00:00 GMT")),
            Variable = structure(list(varName = "tas"), units = "K", description = "temperature"))
  attr(g$Data, "dimensions") <- c("time", "lat", "lon")
  out <- griddata_to_nc(g, tempfile(fileext = ".nc"))
  nc <- ncdf4::nc_open(out)
  on.exit(ncdf4::nc_close(nc))
  expect_equal(dim(ncdf4::ncvar_get(nc, "tas")), c(4, 3, 2))
})
