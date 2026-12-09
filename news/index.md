# Changelog

## rgeoproc 0.2.0

### New functions

- [`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md)
  fits a stationary GEV per cell to block maxima (L-moments with ‘lmom’,
  or MLE with ‘extRemes’) with
  [`terra::app()`](https://rspatial.github.io/terra/reference/app.html),
  so global grids need no tiling. It writes one raster per return period
  plus diagnostics (location, scale, shape, number of maxima, fit
  status, clamping flag), returns NA for short or constant series, and
  has an explicit `bounds` argument.
- [`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md)
  builds annual or monthly maxima (or minima, sums, means) from one or
  more NetCDF files, using the CF calendar.
- [`hazard_damage_wind()`](https://artessen.github.io/rgeoproc/reference/hazard_damage_wind.md):
  Emanuel (2011) sigmoid impact function, with the default parameters of
  Eberenz et al. (2021).
- [`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md):
  expected annual damage by trapezoidal integration over annual
  exceedance probability, with explicit tail options (`tail`, `p_zero`).
- [`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md):
  line length or density per cell (e.g. roads).
- [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md):
  depth and volume of closed depressions (GRASS `r.fill.dir`).
- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
  (experimental): surface-water flooding with GRASS `r.sim.water`,
  writing maximum depth, discharge and derived velocity. It fails a
  mass-balance check with GRASS 8.4.2 and is not validated; see its help
  page.
- [`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md):
  tiled download of a WMS layer to GeoTIFF through GDAL, with correct
  axis order for WMS 1.3.0.

### Changes

- [`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md)
  gains `normalised_sum`.
- [`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md)
  accepts several files (stacked in order) and a `dates` argument for
  column labels, and accepts non-NetCDF rasters.
- The deprecated legacy `f*()` aliases were removed, as announced.
  PORTING.md keeps the old-to-new name map.
- New vignette “Getting started with rgeoproc”, GitHub Actions
  `R CMD check` (Linux, macOS, Windows) and a pkgdown site.

## rgeoproc 0.1.0

- First release as an R package, porting the R_raster script collection
  (37 functions) to `sf`, `terra` and `rgrass`. See PORTING.md for
  behaviour changes and bugs fixed.
- [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md):
  the silt texture class now takes the silt loam Green-Ampt parameters;
  R_raster assigned it the sand values.
- Documentation of
  [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
  corrected (conductivity in cm/h is the Green-Ampt wetted-zone value of
  Rawls et al. 1983, not the saturated one; suction head in cm) and full
  references added to
  [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md).
- Legacy `f*()` names kept as deprecated wrappers, to be removed in
  0.2.0.
