# Decode the CF time axis of a NetCDF file

Converts the time coordinate of a NetCDF file to ISO 8601 date-time
strings with 'CFtime', honouring the CF calendar (`standard`,
`gregorian`, `proleptic_gregorian`, `julian`, `noleap`/`365_day`,
`all_leap`/`366_day`, `360_day`). Also supports absolute axes such as
`"day as %Y%m%d.%f"`.

## Usage

``` r
nc_time(nc, time_name = "time")
```

## Arguments

- nc:

  Path to a NetCDF file, or an open `ncdf4` handle.

- time_name:

  Name of the time dimension (default `"time"`).

## Value

A character vector of date-times, one per time step: `"YYYY-MM-DD"` when
every step falls at midnight, `"YYYY-MM-DDThh:mm:ss"` otherwise.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)

## Examples

``` r
if (requireNamespace("ncdf4", quietly = TRUE) && requireNamespace("CFtime", quietly = TRUE)) {
  nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
  head(nc_time(nc))
}
#> [1] "2000-01-15" "2000-02-15" "2000-03-15" "2000-04-15" "2000-05-15"
#> [6] "2000-06-15"
```
