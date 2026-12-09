# Polygonise a raster

Converts connected groups of cells with the same value into polygons
(one feature per connected region, as `gdal_polygonize`). NoData cells
are skipped.

## Usage

``` r
raster_polygonize(input, output, field = "DN", overwrite = FALSE)
```

## Arguments

- input:

  Path to the input raster (first band is used).

- output:

  Output vector path; the format follows the extension (e.g. `.gpkg`,
  `.shp`).

- field:

  Name of the attribute holding the cell value (default `"DN"`).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The output path, invisibly.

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
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
classes <- tempfile(fileext = ".tif")
raster_reclassify(dem, classes, cbind(c(0, 105, 115), c(105, 115, 200), 1:3), datatype = "INT1U")
out <- tempfile(fileext = ".gpkg")
raster_polygonize(classes, out, field = "class")
sf::st_read(out, quiet = TRUE)
#> Simple feature collection with 3 features and 1 field
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 4e+06 ymin: 3e+06 xmax: 4005000 ymax: 3004000
#> Projected CRS: ETRS89-extended / LAEA Europe
#>   class                           geom
#> 1     1 POLYGON ((4002400 3000500, ...
#> 2     2 POLYGON ((4002400 3001500, ...
#> 3     3 POLYGON ((4e+06 3004000, 4e...
```
