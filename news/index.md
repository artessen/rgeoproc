# Changelog

## rgeoproc (development version)

Changes to
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
from the Tier 1 validation (see `validation/TIER1_REPORT.md`):

- The outermost ring of cells was dropped (NULL slope derivatives);
  `r.slope.aspect` now runs with `-e`.
- Default `output_step` is now 1 minute: SIMWE does not write its final
  state with time-series output, and a coarse interval missed the steady
  state.
- Default `nwalkers` is now 25 per cell; the GRASS default of 2 per cell
  biased steady depth by about 7 %.
- Default `nwalkers` counts valid DEM cells only. It counted NoData
  cells too, which on a clipped valley DEM (Environment Agency Test 5,
  18 % valid) meant 5.5 times too many walkers and a run time of many
  hours.
- The steady-state flag no longer marks a run that used its full
  duration as steady.
- Documented that closed depressions never reach steady state and that
  open domain edges lose water through diffusion.

Validation against LISFLOOD-FP and Itzi (Tier 3, see
`validation/TIER3_REPORT.md`):
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
meets the acceptance criteria only for steady flow on freely draining
terrain (a tilted V-catchment at moderate rain and low roughness). It
fails on a valley floor (Environment Agency Test 5) and on urban terrain
(Rimini), because SIMWE has no backwater and misses water ponded
upstream of a constriction. The help page now has a section “Validation
and where to use it” that states where the function should and should
not be used. A sensitivity study (Tier 4, `validation/TIER4_REPORT.md`)
kept the defaults of `hmax`, `diffusion_coeff` and `nwalkers`, and found
that the channel depth bias grows with finer resolution.

## rgeoproc 0.2.2

- Every exported function has a runnable example, using small synthetic
  files shipped in `inst/extdata` (a DEM, districts, rain gauges, roads,
  a monthly NetCDF and annual wind maxima). Examples that need GRASS
  GIS, CDO or network access are not run.
- New option `rgeoproc.threads` limits the number of threads GDAL uses
  for compression and warping (default: all cores).
- Tests that need GRASS GIS or CDO are skipped on CRAN.

## rgeoproc 0.2.1

- Fixed: vector files are read with
  [`sf::st_read()`](https://r-spatial.github.io/sf/reference/st_read.html)
  instead of
  [`sf::read_sf()`](https://r-spatial.github.io/sf/reference/st_read.html),
  which needs the ‘tibble’ package that sf only suggests. 0.2.0 failed
  on clean installations (all CI jobs failed building the vignette).
- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
  is reframed as a steady-state tool. The 0.2.0 “mass-balance failure”
  was traced to how SIMWE works: it accumulates the Manning flux
  (h^{5/3}), moves walkers at the velocity of 1 m deep flow and labels
  each iteration as four time steps, so its approach to steady state is
  not a physical hydrograph, while the steady state is consistent with
  continuity and Manning. The function now returns `steady_state` and
  `last_minute` attributes, warns when the run ends before steady state,
  gives a clearer error when the run is too short to write any output,
  and no longer warns on every session. See ROADMAP.md, section 4.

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
- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md):
  surface-water flooding with GRASS `r.sim.water`, writing maximum
  depth, discharge and derived velocity (released as experimental; see
  0.2.1).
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
