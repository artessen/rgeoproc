# Synthetic test data written to a per-test temporary directory.

make_raster <- function(path = tempfile(fileext = ".tif"),
                        nrows = 20,
                        ncols = 30,
                        crs = "EPSG:3035",
                        na_cells = integer(0),
                        values = NULL,
                        datatype = "FLT4S") {
  r <- terra::rast(nrows = nrows, ncols = ncols, xmin = 4e6, xmax = 4e6 + ncols * 100,
                   ymin = 3e6, ymax = 3e6 + nrows * 100, crs = crs)
  terra::values(r) <- if (is.null(values)) seq_len(terra::ncell(r)) else values
  if (length(na_cells)) r[na_cells] <- NA
  terra::writeRaster(r, path, datatype = datatype, overwrite = TRUE)
  path
}

make_polygon <- function(path = tempfile(fileext = ".gpkg"),
                         xmin = 4000500,
                         xmax = 4001500,
                         ymin = 3000500,
                         ymax = 3001200,
                         crs = 3035) {
  bb <- sf::st_bbox(c(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax), crs = sf::st_crs(crs))
  p <- sf::st_sf(id = 1L, geometry = sf::st_as_sfc(bb))
  sf::write_sf(p, path, quiet = TRUE)
  path
}

has_cmd <- function(cmd) nzchar(Sys.which(cmd))

make_nc <- function(path = tempfile(fileext = ".nc"),
                    calendar = "standard") {
  testthat::skip_if_not_installed("ncdf4")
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


# Read a vector file without requiring tibble (as the package does).
read_vec <- function(x, ...) sf::st_read(x, quiet = TRUE, ...)

# CRAN allows at most two cores in tests.
options(rgeoproc.threads = 2)
