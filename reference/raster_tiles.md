# Split a raster into tiles

Cuts a raster into `nx` by `ny` tiles of (nearly) equal size, written as
`<input>_<xoff>.<yoff>.<xsize>.<ysize>_tile.tif` in `out_dir`.

## Usage

``` r
raster_tiles(
  input,
  nx = 2,
  ny = 2,
  out_dir = dirname(input),
  grid = FALSE,
  ncores = 1,
  gdal_options = gdal_co(),
  overwrite = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- nx, ny:

  Number of tiles along x (columns) and y (rows).

- out_dir:

  Output directory (default: the input's directory).

- grid:

  Logical. Also write a GeoPackage `<input>_tiles.gpkg` with the tile
  footprints and their `id`?

- ncores:

  Number of parallel processes (forked; 1 on Windows).

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The tile paths, invisibly.

## See also

Other raster:
[`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md),
[`raster_assign_crs()`](https://artessen.github.io/rgeoproc/reference/raster_assign_crs.md),
[`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md),
[`raster_centroids()`](https://artessen.github.io/rgeoproc/reference/raster_centroids.md),
[`raster_clip()`](https://artessen.github.io/rgeoproc/reference/raster_clip.md),
[`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md),
[`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md),
[`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md),
[`raster_grid()`](https://artessen.github.io/rgeoproc/reference/raster_grid.md),
[`raster_mask_binary()`](https://artessen.github.io/rgeoproc/reference/raster_mask_binary.md),
[`raster_mosaic()`](https://artessen.github.io/rgeoproc/reference/raster_mosaic.md),
[`raster_nodata_to_value()`](https://artessen.github.io/rgeoproc/reference/raster_nodata_to_value.md),
[`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md),
[`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md),
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
tiles <- raster_tiles(dem, nx = 2, ny = 2, out_dir = tempfile(), grid = TRUE)
basename(tiles)
#> [1] "dem_0.0.25.20_tile.tif"   "dem_25.0.25.20_tile.tif" 
#> [3] "dem_0.20.25.20_tile.tif"  "dem_25.20.25.20_tile.tif"
```
