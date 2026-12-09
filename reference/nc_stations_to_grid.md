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
