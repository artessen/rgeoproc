# Write a climate4R grid object to NetCDF

Converts a `climate4R` grid (as returned by `loadeR::loadGridData()`)
with dimensions lon, lat and time to a CF NetCDF-4 file. Time stamps are
set at the middle of each start/end interval, in days since 1970-01-01.

## Usage

``` r
griddata_to_nc(grid, output, overwrite = FALSE)
```

## Arguments

- grid:

  A climate4R grid list with `Data`, `xyCoords`, `Dates` and `Variable`
  elements.

- output:

  Output NetCDF path.

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

## See also

Other netcdf:
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)
