# Zonal statistics of a NetCDF time series over polygons

For every polygon and time step, summarises the covered cells with
[`exactextractr::exact_extract()`](https://isciences.gitlab.io/exactextractr/reference/exact_extract.html)
(partial cells weighted by their covered fraction). Writes a CSV
(attributes plus one column per time step) and a GeoPackage with the
same table. `input` may be several files on the same grid (e.g. one file
per month or year), stacked in the order given; it may also be any
raster format, not only NetCDF.

## Usage

``` r
nc_zonal_stats(
  polygons,
  input,
  output = NULL,
  var = NULL,
  fun = "mean",
  dates = NULL,
  layer = NULL,
  ncores = 1,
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

  Summary operation of `exact_extract()`, see
  [`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md).

- dates:

  Optional labels, one per layer of the stacked input, used as column
  names (e.g. dates parsed from file names). By default the decoded time
  stamps, or the layer names when the files carry no time.

- layer:

  Layer name for `polygons`, if needed.

- ncores:

  Number of parallel processes (forked; 1 on Windows).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

A data frame (polygon attributes plus one column per time step),
invisibly.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)

## Examples

``` r
if (requireNamespace("exactextractr", quietly = TRUE)) {
  nc <- system.file("extdata", "pr_monthly.nc", package = "rgeoproc")
  aoi <- sf::st_sf(id = 1, geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 11, xmax = 13,
                  ymin = 45, ymax = 47), crs = sf::st_crs(4326))))
  df <- nc_zonal_stats(aoi, nc, tempfile(fileext = ".csv"))
  df[, 1:4]
}
#>   id X2000.01.15 X2000.02.15 X2000.03.15
#> 1  1    32.04375       39.05    61.34375
```
