# Zonal statistics of a NetCDF time series over one region, with CDO

Masks the NetCDF variable to the union of `polygons` and computes one
CDO field statistic per time step. On lon-lat grids the statistics are
weighted by cell area; on projected grids cells are weighted equally.
Requires the `cdo` command-line tool.

## Usage

``` r
nc_zonal_stats_cdo(
  polygons,
  input,
  output = NULL,
  var = NULL,
  fun = "fldmean",
  layer = NULL,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- polygons:

  Polygon layer (path or `sf`).

- input:

  Path(s) to the NetCDF file(s), stacked in the order given.

- output:

  Output CSV path. Defaults to `<first input>_<fun>.csv`.

- var:

  Variable name. Defaults to the first variable.

- fun:

  CDO field operator: `"fldmean"` (default), `"fldavg"`, `"fldmin"`,
  `"fldmax"`, `"fldrange"`, `"fldsum"`, `"fldstd"`, `"fldstd1"`,
  `"fldvar"`, `"fldvar1"`, or `"fldpctl,<p>"`.

- layer:

  Layer name for `polygons`, if needed.

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

A data frame with columns `time` and the variable, invisibly. Also
written to `output`.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs the CDO command-line tool
nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
aoi <- sf::st_sf(id = 1, geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 11, xmax = 13,
                ymin = 45, ymax = 47), crs = sf::st_crs(4326))))
nc_zonal_stats_cdo(aoi, nc, tempfile(fileext = ".csv"))
} # }
```
