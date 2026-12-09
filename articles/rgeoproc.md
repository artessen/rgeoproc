# Getting started with rgeoproc

rgeoproc works file to file: every function reads its inputs from disk,
writes its output to disk and returns the output path. Rasters are
processed block by block by GDAL and terra, so the same calls work on a
country-sized test file and on a global grid that does not fit in
memory. This vignette runs on small synthetic data written to a
temporary folder.

``` r

library(rgeoproc)
d <- tempfile("rgeoproc-")
dir.create(d)

# A 1 km elevation-like grid and a coarser population-like grid, in EPSG:3035
dem <- terra::rast(nrows = 100, ncols = 100, xmin = 4e6, xmax = 4.1e6, ymin = 3e6, ymax = 3.1e6,
                   crs = "EPSG:3035")
terra::values(dem) <- seq_len(terra::ncell(dem)) %% 997
terra::writeRaster(dem, file.path(d, "dem.tif"))

pop <- terra::aggregate(dem, 4) * 0 + 250
terra::writeRaster(pop, file.path(d, "pop.tif"))

# A study area and two districts
aoi <- sf::st_sf(id = 1:2, geometry = sf::st_sfc(
  sf::st_polygon(list(rbind(c(4.01e6, 3.01e6), c(4.05e6, 3.01e6), c(4.05e6, 3.06e6), c(4.01e6, 3.06e6), c(4.01e6, 3.01e6)))),
  sf::st_polygon(list(rbind(c(4.05e6, 3.01e6), c(4.09e6, 3.01e6), c(4.09e6, 3.06e6), c(4.05e6, 3.06e6), c(4.05e6, 3.01e6)))),
  crs = 3035))
sf::write_sf(aoi, file.path(d, "districts.gpkg"))
```

## Clip, align and summarise

A typical preparation chain clips a large raster to a study area, puts a
second dataset on the same grid, and summarises both per district.

``` r

dem_aoi <- raster_clip(file.path(d, "dem.tif"), file.path(d, "districts.gpkg"),
                       file.path(d, "dem_aoi.tif"), crop_to_cutline = TRUE)

# Population is a count: resample with "sum" and keep the total exact
pop_aoi <- raster_align(file.path(d, "pop.tif"), ref = dem_aoi, output = file.path(d, "pop_aoi.tif"),
                        method = "sum", normalised_sum = TRUE)

z <- vector_zonal_stats(file.path(d, "districts.gpkg"), dem_aoi, file.path(d, "districts_dem.gpkg"),
                        fun = "mean", field = "mean_elev")
sf::st_drop_geometry(z)
#> # A tibble: 2 × 2
#>      id mean_elev
#> * <int>     <dbl>
#> 1     1      498.
#> 2     2      509.
```

## From annual maxima to expected annual damage

Return levels come from block maxima, one layer per year. Here 40
synthetic annual maxima of wind speed (m/s) are fitted per cell with a
GEV distribution by L-moments. The fit is stationary and the record is
40 years long, so the 250-year level is an extrapolation and only
indicative.

``` r

set.seed(1)
wind <- terra::rast(nrows = 20, ncols = 20, nlyrs = 40, crs = "EPSG:3035",
                    xmin = 4e6, xmax = 4.02e6, ymin = 3e6, ymax = 3.02e6)
terra::values(wind) <- lmom::quagev(stats::runif(terra::ncell(wind) * 40), c(30, 6, 0.05))
terra::writeRaster(wind, file.path(d, "wind_annual_max.tif"))

rp <- c(10, 50, 100, 250)
rl <- raster_return_levels(file.path(d, "wind_annual_max.tif"), rp, d, prefix = "wind")
diag <- terra::rast(rl[["diagnostics"]])
terra::global(diag[["shape"]], "mean", na.rm = TRUE)
#>             mean
#> shape -0.0602032
```

Each return level becomes a damage layer through the Emanuel impact
function, multiplied by an exposed value, and the damage layers are
integrated over annual exceedance probability.

``` r

exposure <- terra::rast(terra::rast(rl[["RP10"]]), vals = 1e6)
damage <- lapply(rp, function(t) {
  hazard_damage_wind(terra::rast(rl[[paste0("RP", t)]]), exposure)
})
ead <- risk_ead(terra::rast(damage), rp, tail = "constant")
terra::global(ead, "mean", na.rm = TRUE)
#>         mean
#> ead 10855.25
```

The tail convention is part of the result: `tail = "truncate"` counts
nothing beyond the longest return period, `tail = "constant"` holds its
damage for rarer events, and `p_zero` sets where damage falls to zero on
the frequent side.

## Harmonising a dataset for one country

The R_raster country-extraction scripts all followed the same chain.
With rgeoproc each step is one call (not run here, as it needs real
data):

``` r

adm <- "RWA_ADM.gpkg"                               # country boundary
ref <- "RWA_population_2020.tif"                    # target grid

raster_clip("GHS_BUILT_V_100m.tif", adm, "built_bbox.tif")            # cut to the country
raster_reproject("built_bbox.tif", "EPSG:4326", "built_4326.tif",
                 method = "average")                                    # change CRS
raster_calc("built_4326.tif", "built_frac.tif", operator = "/", value = 10000)  # m3 per cell to fraction
raster_align("built_frac.tif", ref, "RWA_built_2020.tif", method = "average")  # onto the target grid
```

## Urban and rural population with GHS-SMOD

Splitting population by settlement class is a reclassification followed
by raster algebra:

``` r

urban_classes <- cbind(c(10, 11, 12, 13, 21, 22, 23, 30), c(0, 0, 0, 0, 1, 1, 1, 1))
raster_reclassify("GHS_SMOD.tif", "smod_urban.tif", urban_classes, datatype = "INT1U")
raster_calc("GHS_POP.tif", "pop_urban.tif", operator = "*", value = "smod_urban.tif")
```
