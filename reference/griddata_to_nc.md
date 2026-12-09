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

## Examples

``` r
if (requireNamespace("ncdf4", quietly = TRUE)) {
  grid <- list(Data = array(1:24, c(2, 3, 4)), xyCoords = list(x = 1:4, y = 1:3),
               Dates = list(start = paste0("2000-01-0", 1:2, " 00:00:00 GMT"),
                            end = paste0("2000-01-0", 2:3, " 00:00:00 GMT")),
               Variable = structure(list(varName = "tas"), units = "K",
                                    description = "air temperature"))
  attr(grid$Data, "dimensions") <- c("time", "lat", "lon")
  out <- griddata_to_nc(grid, tempfile(fileext = ".nc"))
  terra::rast(out)
}
#> class       : SpatRaster
#> size        : 3, 4, 2  (nrow, ncol, nlyr)
#> dimensions  : lon, lat, time (4, 3, 2)
#> resolution  : 1, 1  (x, y)
#> extent      : 0.5, 4.5, 0.5, 3.5  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source      : file213b5b39241d.nc
#> varname     : tas (air temperature)
#> names       : tas_1, tas_2
#> unit        : K
#> time (days) : 2000-01-01 to 2000-01-02 (2 steps)
```
