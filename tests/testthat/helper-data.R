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
