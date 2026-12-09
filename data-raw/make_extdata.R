# Builds the small synthetic example files in inst/extdata used by the help
# page examples. Run from the package root: Rscript data-raw/make_extdata.R
set.seed(2026)
out <- "inst/extdata"
dir.create(out, showWarnings = FALSE, recursive = TRUE)

# DEM: 40 x 50 cells of 100 m in EPSG:3035, a valley draining south, with a
# closed depression and a few missing cells.
dem <- terra::rast(nrows = 40, ncols = 50, xmin = 4000000, xmax = 4005000,
                   ymin = 3000000, ymax = 3004000, crs = "EPSG:3035")
xy <- terra::xyFromCell(dem, seq_len(terra::ncell(dem)))
z <- 100 + (xy[, 2] - 3000000) * 0.01 + abs(xy[, 1] - 4002500) * 0.004
z <- z - 3 * exp(-((xy[, 1] - 4001200)^2 + (xy[, 2] - 3002600)^2) / 2e5)
terra::values(dem) <- round(z, 2)
dem[c(205, 206, 255, 256)] <- NA
names(dem) <- "elevation"
terra::writeRaster(dem, file.path(out, "dem.tif"), datatype = "FLT4S", overwrite = TRUE,
                   gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))

# Two districts covering the DEM interior.
poly <- function(x0, x1, y0, y1) sf::st_polygon(list(rbind(c(x0, y0), c(x1, y0), c(x1, y1), c(x0, y1), c(x0, y0))))
districts <- sf::st_sf(name = c("West", "East"), population = c(1200L, 800L),
                       geometry = sf::st_sfc(poly(4000300, 4002500, 3000300, 3003700),
                                             poly(4002500, 4004700, 3000300, 3003700), crs = 3035))
sf::write_sf(districts, file.path(out, "districts.gpkg"), delete_dsn = TRUE, quiet = TRUE)

# Rain gauges with a measured value.
pts <- sf::st_sample(sf::st_as_sfc(sf::st_bbox(dem)), 25)
gauges <- sf::st_sf(rain_mm = round(stats::runif(25, 20, 60), 1), geometry = pts)
sf::write_sf(gauges, file.path(out, "gauges.gpkg"), delete_dsn = TRUE, quiet = TRUE)

# Two roads.
roads <- sf::st_sf(type = c("primary", "secondary"), geometry = sf::st_sfc(
  sf::st_linestring(rbind(c(4000100, 3002000), c(4004900, 3002100))),
  sf::st_linestring(rbind(c(4002400, 3000100), c(4002600, 3003900))), crs = 3035))
sf::write_sf(roads, file.path(out, "roads.gpkg"), delete_dsn = TRUE, quiet = TRUE)

# Monthly precipitation, 2 years, 10 x 8 lon-lat grid (NetCDF, noleap calendar).
lon <- ncdf4::ncdim_def("lon", "degrees_east", seq(10.25, 14.75, 0.5))
lat <- ncdf4::ncdim_def("lat", "degrees_north", seq(44.25, 47.75, 0.5))
days <- cumsum(c(0, rep(c(31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31), 2)))[1:24] + 14
tim <- ncdf4::ncdim_def("time", "days since 2000-01-01", days, unlim = TRUE, calendar = "noleap")
pr <- ncdf4::ncvar_def("pr", "mm", list(lon, lat, tim), missval = -9999,
                       longname = "monthly precipitation", prec = "float")
nc <- ncdf4::nc_create(file.path(out, "pr_monthly.nc"), pr)
season <- 60 + 40 * sin(2 * pi * (seq_len(24) - 3) / 12)
vals <- array(stats::rgamma(10 * 8 * 24, shape = 4, scale = rep(season, each = 80) / 4), c(10, 8, 24))
ncdf4::ncvar_put(nc, pr, round(vals, 1))
ncdf4::nc_close(nc)

# 30 annual maxima of wind speed (m/s) on a 10 x 10 grid, GEV distributed.
am <- terra::rast(nrows = 10, ncols = 10, nlyrs = 30, xmin = 4000000, xmax = 4005000,
                  ymin = 3000000, ymax = 3005000, crs = "EPSG:3035")
terra::values(am) <- lmom::quagev(stats::runif(100 * 30), c(28, 5, -0.05))
names(am) <- paste0("y", 1991:2020)
terra::writeRaster(am, file.path(out, "wind_annual_max.tif"), datatype = "FLT4S", overwrite = TRUE,
                   gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))

print(file.info(list.files(out, full.names = TRUE))[, "size", drop = FALSE])
