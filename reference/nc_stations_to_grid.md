# Grid a station-based NetCDF time series

Converts a NetCDF file whose variable is indexed by station and time
(with station coordinate variables) into a regular grid, averaging the
stations that fall in the same cell, and writes a NetCDF-4 file
`<file>_lonlat.nc` with dimensions `lon`, `lat`, `time` (or `x`, `y`,
`time` for a projected `crs`).

## Usage

``` r
nc_stations_to_grid(
  files,
  var = NULL,
  x_name = "station_x_coordinate",
  y_name = "station_y_coordinate",
  time_name = "time",
  crs = "EPSG:4326",
  nrows = 180,
  ncols = 360,
  out_dir = NULL,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- files:

  Character vector of NetCDF paths.

- var:

  Variable name. Defaults to the first variable.

- x_name, y_name:

  Names of the station coordinate variables.

- time_name:

  Name of the time dimension.

- crs:

  CRS of the station coordinates.

- nrows, ncols:

  Size of the output grid, which spans the stations.

- out_dir:

  Output directory. Defaults to each file's directory.

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The written paths, invisibly.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)

## Examples

``` r
if (requireNamespace("ncdf4", quietly = TRUE)) {
  # A small station file: 4 stations, 2 time steps
  st <- ncdf4::ncdim_def("stations", "", 1:4, create_dimvar = FALSE)
  tm <- ncdf4::ncdim_def("time", "days since 2000-01-01", 0:1, unlim = TRUE)
  vx <- ncdf4::ncvar_def("station_x_coordinate", "degrees_east", st)
  vy <- ncdf4::ncvar_def("station_y_coordinate", "degrees_north", st)
  vz <- ncdf4::ncvar_def("wl", "m", list(st, tm), missval = -9999)
  f <- tempfile(fileext = ".nc")
  nc <- ncdf4::nc_create(f, list(vz, vx, vy))
  ncdf4::ncvar_put(nc, vx, c(0.1, 0.2, 9.9, 9.8))
  ncdf4::ncvar_put(nc, vy, c(0.1, 0.2, 9.9, 9.8))
  ncdf4::ncvar_put(nc, vz, matrix(c(1, 3, 10, 10, 2, 4, 20, 20), 4))
  ncdf4::nc_close(nc)
  out <- nc_stations_to_grid(f, nrows = 2, ncols = 2, out_dir = tempdir(), overwrite = TRUE)
  terra::rast(out)
}
#> class       : SpatRaster
#> size        : 2, 2, 2  (nrow, ncol, nlyr)
#> dimensions  : lon, lat, time (2, 2, 2)
#> resolution  : 4.9, 4.9  (x, y)
#> extent      : 0.1, 9.9, 0.1, 9.9  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source      : file213730c308af_lonlat.nc
#> varname     : wl
#> names       : wl_1, wl_2
#> unit        : m
#> time (days) : 2000-01-01 to 2000-01-02 (2 steps)
```
