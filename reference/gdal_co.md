# Default GDAL creation options for GeoTIFF outputs

DEFLATE-compressed, BigTIFF-safe, multi-threaded GeoTIFF creation
options, used as the default `gdal_options` of every function that
writes a raster.

## Usage

``` r
gdal_co(predictor = 1, zlevel = 9)
```

## Arguments

- predictor:

  GDAL `PREDICTOR` value: 1 (none), 2 (horizontal differencing, good for
  integers) or 3 (floating point).

- zlevel:

  DEFLATE compression level (1 to 9).

## Value

A character vector of `KEY=VALUE` creation options.

## Details

GDAL compression and warping use all CPU cores by default. Set
`options(rgeoproc.threads = 2)` (or any number, or `"ALL_CPUS"`) to
limit them, e.g. on shared machines.

## Examples

``` r
gdal_co()
#> [1] "NUM_THREADS=ALL_CPUS" "BIGTIFF=IF_SAFER"     "COMPRESS=DEFLATE"    
#> [4] "PREDICTOR=1"          "ZLEVEL=9"             "TILED=YES"           
gdal_co(predictor = 3)
#> [1] "NUM_THREADS=ALL_CPUS" "BIGTIFF=IF_SAFER"     "COMPRESS=DEFLATE"    
#> [4] "PREDICTOR=3"          "ZLEVEL=9"             "TILED=YES"           
```
