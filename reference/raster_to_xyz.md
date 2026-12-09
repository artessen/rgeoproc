# Convert a raster to an XYZ or CSV table

Writes one line per cell with the x and y coordinates of the cell centre
and its value, with a header line.

## Usage

``` r
raster_to_xyz(
  input,
  output,
  csv = tolower(tools::file_ext(output)) == "csv",
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- input:

  Path to the input raster.

- output:

  Output path (`.xyz` or `.csv`).

- csv:

  Logical. Use comma separators? Defaults to `TRUE` when `output` ends
  in `.csv`.

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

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
[`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md),
[`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md),
[`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md),
[`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md),
[`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md),
[`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md),
[`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)

## Examples

``` r
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
out <- tempfile(fileext = ".csv")
raster_to_xyz(dem, out)
head(utils::read.csv(out))
#>         X       Y     Z
#> 1 4000050 3003950 149.3
#> 2 4000150 3003950 148.9
#> 3 4000250 3003950 148.5
#> 4 4000350 3003950 148.1
#> 5 4000450 3003950 147.7
#> 6 4000550 3003950 147.3
```
