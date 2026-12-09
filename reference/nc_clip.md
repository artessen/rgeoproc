# Clip a NetCDF variable to polygons

Crops a gridded NetCDF variable to the bounding box of a polygon layer
and, by default, masks the cells outside the polygons (cells touched by
the boundary are kept). Writes a compressed NetCDF-4 file. The grid must
be regular (e.g. after `cdo setgridtype,regular`).

## Usage

``` r
nc_clip(
  input,
  polygons,
  output = NULL,
  var = NULL,
  layer = NULL,
  feature = NULL,
  crop_to_cutline = TRUE,
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input NetCDF file.

- polygons:

  Polygon layer (path or `sf`).

- output:

  Output path. Defaults to `<input>_clip.nc`.

- var:

  Variable name. Defaults to the first variable.

- layer:

  Layer name for `polygons`, if needed.

- feature:

  Optional row indices of `polygons` to use (default: all).

- crop_to_cutline:

  Logical. Mask cells outside the polygons?

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

The output path, invisibly.

## See also

Other netcdf:
[`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md),
[`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md),
[`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md),
[`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md),
[`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md),
[`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)
