# Roadmap

**Status (2026-12-09): all candidates below were implemented in rgeoproc
0.2.0**, with the outcome of each recorded in its section.
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
was first released as experimental after failing the mass-balance gate
set here. The investigation in section 4 traced that to how SIMWE
represents time, and the function was reframed as a steady-state tool
(0.2.1). The assessment that led to 0.2.0 is kept for reference.

Candidate functions for rgeoproc 0.2.0, assessed on 2026-12-09. They
come from two places: the development prototypes left out of 0.1.0, and
scripts written after R_raster (2023 to 2025) for dataset preparation
and hazard analysis. Neither source is public. Each candidate is judged
on fit with the package (file-to-file geoprocessing for large raster,
vector and NetCDF data, with hazard and risk helpers), effort, and what
has to be resolved before it can be called stable.

## Summary

| Priority | Proposed function | Source | Effort | Status before work |
|----|----|----|----|----|
| 1 | [`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md) | Per-cell GEV fitting scripts (2024) | Medium | Working prototype; tiling and flipped-tile workarounds |
| 1 | [`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md) | CDO annual-maximum script (2023) | Low | Trivial |
| 2 | [`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md) | `fRasterFitFunction_DEVELOP.R` | Medium | Prototype; method to be replaced |
| 2 | [`hazard_damage_wind()`](https://artessen.github.io/rgeoproc/reference/hazard_damage_wind.md) | `fRasterFitFunction_DEVELOP.R` | Low | Prototype; reference to verify |
| 3 | [`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md) | Road-density script (2023) | Low | Working script |
| 3 | Enhancements to 0.1.0 functions | Newer copies of ported functions | Low | Working variants |
| 4 | [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md) (steady state) and [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md) | `fRasterHazardPluvialFlood_DEVELOP.R`, `GRASSFloodHazardModelling.R` | Medium to high | Stub plus a working script; needs validation |
| 5 | [`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md) | WMS download scripts (2024) | Low | Working scripts, dataset-specific |
| No | Dataset-specific workflows | Country extraction, urban/rural split, summaries | None | Better as vignette examples |

## 1. Return levels from annual maxima

**Source.** Scripts fitting a GEV distribution per cell to stacks of
annual maxima (agricultural stress index, heatwave duration and
intensity), writing one return-level raster per return period, with
follow-up scripts that flip some output tiles and clamp values to 0 to
100.

**Proposed API.**
`raster_return_levels(input, return_periods, out_dir, distribution = "gev", method = c("lmoments", "mle"), min_years = 20, bounds = NULL, diagnostics = TRUE)`,
plus `nc_block_maxima(files, block = "year", fun = "max")` to build the
input from a daily or monthly NetCDF series
([`terra::tapp()`](https://rspatial.github.io/terra/reference/tapp.html),
or CDO when available).

**Assessment.** High value and a direct fit: return levels are a core
output of hazard work and the scripts already exist. The port also
removes two real defects:

- **Flipped tiles.** Some output tiles came out flipped vertically “for
  some weird reason” and were fixed by hand afterwards. The cause was
  not identified. Rebuilding a regular raster from
  [`as.array()`](https://rdrr.io/r/base/array.html) output with
  `matrix(..., byrow = FALSE)` and `rast(vals = )`, as the scripts do,
  keeps the correct cell order (checked on 2026-12-09). The more likely
  suspect is how individual `cdo distgrid` tiles were read, for example
  with a different latitude orientation. A
  [`terra::app()`](https://rspatial.github.io/terra/reference/app.html)
  implementation needs neither the tiles nor the manual reconstruction,
  and a cell-order test on a global grid becomes part of the acceptance
  tests.
- **Memory.** [`as.array()`](https://rdrr.io/r/base/array.html) loads
  the whole stack, which is why the inputs had to be pre-split with
  `cdo distgrid`.
  [`terra::app()`](https://rspatial.github.io/terra/reference/app.html)
  works block by block, so the split is no longer needed.

**Before it is stable.**

- Fit with ‘lmom’ (L-moments, pure R, fast). Make MLE through ‘extRemes’
  an optional extra.
- Write the shape parameter, the number of valid years and a fit-failure
  flag as diagnostic layers.
- Return NA for all-zero, constant and too-short series.
- Document that a stationary GEV is assumed, and the effect of the
  record length on long return periods.
- Replace the post-hoc 0 to 100 clamp with an explicit `bounds` argument
  that is reported, not hidden.
- Stop hard-coding EPSG:4326.

**Tests.** Recover known parameters from synthetic GEV samples, check
cell order on a non-square raster, and check the NA and short-record
cases.

**Outcome (0.2.0).** Implemented as specified with ‘lmom’ (default) and
‘extRemes’ (MLE). Tests recover the location on a 3 by 4 grid with
distinct values per cell (cell order preserved), match the true 100-year
level within tolerance, agree between L-moments and MLE on a 200-year
record, and cover the short, constant and bounded cases.
[`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md)
uses
[`terra::tapp()`](https://rspatial.github.io/terra/reference/tapp.html)
with CF-decoded years, tested across two files with a `noleap` calendar.

## 2. Damage and expected annual damage

**Source.** `fRasterFitFunction_DEVELOP.R`. It is an analysis script
rather than a function, and does two separable things.

**`hazard_damage_wind(hazard, exposure = NULL, v_thresh, v_half, units)`.**
A cubic sigmoid damage fraction, (f = v_n^3 / (1 + v_n^3)) with (v_n =
(v - v\_{thresh}, 0) / (v\_{half} - v\_{thresh})), applied to wind-speed
rasters and optionally multiplied by exposure. The prototype uses 92 and
269 km/h. This is the functional form usually attributed to Emanuel
(2011), but the reference and default parameters must be verified before
release (TODO-verify). Low effort, with a vectorised `terra`
implementation as for
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md).

**`risk_ead(damage, return_periods, tails = c("truncate", "extend"))`.**
Expected annual damage per cell, integrated over annual exceedance
probability. The prototype fits an exponential decay to six points per
cell with ‘drc’ and integrates it from probability 0 to 1. That approach
needs to be replaced rather than ported:

- **Dependencies.** It depends on ‘aomisc’, which is not on CRAN, and on
  ‘mosaic’, ‘mosaicCalc’ and ‘nlme’.
- **Speed.** It runs one nonlinear fit per cell.
- **Extrapolation.** Integrating up to probability 1 extrapolates the
  fitted curve to events every year, which the data do not constrain.

The replacement uses the trapezoidal rule over the supplied return
periods in
[`terra::app()`](https://rspatial.github.io/terra/reference/app.html),
with explicit and documented tail choices (no damage beyond the most
frequent event, or a stated extension). This is the standard risk-curve
integration and needs no fitting. Medium effort, mostly in documenting
the tail conventions.

**Outcome (0.2.0).** Both implemented. The impact function and its
defaults ((V\_{thresh} = 25.7) m/s, (V\_{half} = 74.7) m/s) were checked
against Eberenz et al. (2021, NHESS, <doi:10.5194/nhess-21-393-2021>),
which attributes the form to Emanuel (2011,
<doi:10.1175/WCAS-D-11-00007.1>); both DOIs verified.
[`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md)
offers `tail = "truncate"` or `"constant"` and an optional `p_zero` for
the frequent side, tested against a hand-computed integral.

## 3. Small additions and enhancements

**Outcome (0.2.0).** All three implemented and tested.

- **`vector_line_density(lines, ref = NULL, res = NULL, output, unit = "m")`.**
  Line length per cell (e.g. road density for exposure), with
  `terra::rasterizeGeom(fun = "length")`, from the road-density script.
  Low effort.
- **`raster_rescale(normalised_sum = )`.** A newer copy of
  `fRasterScaleResample()` added sum normalisation, as already exists in
  [`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md)
  and
  [`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md).
  Adding it to
  [`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md)
  keeps the API consistent.
- **Multi-file input to
  [`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md).**
  A newer copy of `fNetCDF_ZonalStats()` accepted one file per time step
  (monthly PM2.5 and night lights), with dates taken from file names.
  The same pattern recurs in several summary scripts. The plan is to
  accept a vector of files and an optional `dates` argument.

## 4. Pluvial flood simulation

**Source.** `fRasterHazardPluvialFlood_DEVELOP.R` is a stub: the inputs
are documented but the function hard-codes a file name and a rainfall of
150 mm/h, and it ends with a to-do list. The working logic is in
`GRASSFloodHazardModelling.R`, which runs GRASS `r.sim.water` with tuned
settings (`diffusion_coeff = 1.5`, `hmax` = a quarter of the cell size,
`nwalkers` = half the cell count) and exports the depth and discharge
time series.

**Proposed API.**
`hazard_pluvial_flood(dem, rain, duration, out_dir, infiltration = NULL, manning = 0.1, output_step = 10, nwalkers = NULL, ncores = 1)`,
writing depth (m) and discharge time series and their maxima.
`infiltration` accepts a constant rate or a raster, so the conductivity
from
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
(cm/h, converted to mm/h) can be used directly. A separate
`raster_depressions(dem)` (GRASS `r.fill.dir`, depth = filled DEM minus
DEM) would give the cheap “bathtub” screening of ponding areas that the
stub was heading towards.

**Assessment.** A good thematic fit: it would close the chain from DEM,
rainfall and soil to depth and velocity, then to
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md).
It is also the riskiest candidate:

- **Stochastic results.** `r.sim.water` is a path-sampling (Monte Carlo)
  model, so results depend on `nwalkers` and the random seed.
- **Cost.** Runtime and memory grow quickly with grid size.
- **No velocity output.** The model writes discharge, not velocity, so
  velocity must be derived as (v = Q / (h , x)). That is an
  approximation and must be documented as one.
- **Constant infiltration.** The infiltration rate is constant in time,
  so Green-Ampt dynamics are not represented.

**Before it is stable.** A synthetic test (tilted plane with a closed
depression and a known storage volume), a mass-balance check, fixed
seeds for reproducibility, and comparison with one reference run (the
Rimini test data in the legacy archive are a candidate). Effort: medium
to high, mostly in validation.

**Outcome (0.2.0).**
[`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md)
passes its known-volume test (a 5 by 5 pit of 1 m on 10 m cells, 2500
m3) and is stable.
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
was reproducible and handled infiltration, but failed the mass-balance
gate as first written: on a gentle synthetic plane at 60 mm/h, the mean
depth at the 4-minute output was 14 mm against 4 mm of rain fallen,
output times followed the internal time step, and runs stopped writing
early. It was released as experimental.

**Investigation and outcome (0.2.1).** The cause is how SIMWE is
formulated, not a GRASS defect. In the GRASS 8.4.2 source
(`raster/r.sim/simlib`):

- **What is accumulated.** Walkers accumulate the Manning flux quantity
  (h^{5/3}), and depth is written as its 3/5 power (`output.c`), so
  volume is not the conserved quantity.
- **Walker velocity.** Without a depth input, walkers move with the
  Manning velocity of a 1 m deep flow (`hh = 1` in `input.c`), far
  faster than shallow sheet flow, so the rising limb is too fast and
  storage overshoots the rain fallen.
- **Time labels.** Each iteration is labelled as four internal time
  steps (`timec = 4` for water).
- **Early stop.** The loop exits once no walker remains in the area
  (`nwalka == 0`), which is steady state. That explains the early end of
  the output.

The steady state itself checks out. On a uniform 300 m plane (60 mm/h, n
= 0.05, S = 0.02), steady discharge was 80 to 88 % of rain times
contributing area, the shortfall being lateral diffusion out of the
10-cell test strip, and the depth at the outlet matched the Manning
relation (h = (q n / )^{3/5}) (0.01884 m simulated against 0.0189 m).
The function is therefore documented as a steady-state tool: equilibrium
depth, discharge and velocity under a sustained rainfall excess rate. It
is not a storm hydrograph, and it overestimates flooding for storms
shorter than the time runoff takes to cross the area. It reports
`steady_state` and warns when `duration` ends the run first. Its tests
now check continuity and the Manning relation at steady state,
reproducibility, zero runoff and the not-steady warning. Validation
against reference flood simulations (Tier 3, December 2026,
`validation/TIER3_REPORT.md`): the function passes only for steady flow
on freely draining terrain and fails on valley floors and urban terrain,
because SIMWE has no backwater. Its help page states where to use it. A
slim Tier 4 sensitivity study on the V-catchment kept the `hmax`,
`diffusion_coeff` and `nwalkers` defaults and found the channel depth
bias grows with finer resolution.

## 5. WMS download

**Source.** Scripts that download FAO GIEWS ASIS layers (agricultural
stress index, drought intensity, vegetation health) by passing WMS
GetMap URLs to `gdal_translate`.

**Proposed API.**
`raster_from_wms(url, layer, bbox, res, crs = "EPSG:4326", output, time = NULL)`.
It writes a GDAL WMS XML description with tiling and caching, which is
more robust than a single global GetMap request of 40320 by 14673
pixels, and converts it with `gdal_utils("translate")`.

**Assessment.** Useful and low effort, but tests need network access, so
they must be skipped offline. Each data provider’s terms of use apply.
The dataset-specific loops (products, seasons, years) stay as scripts.

**Outcome (0.2.0).** Implemented. A live test against a public
OpenStreetMap WMS exposed an axis-order problem: with WMS 1.3.0 and
EPSG:4326, GDAL sent the box in longitude-latitude order and the server
returned a blank image. The function now sets GDAL’s `BBoxOrder` to
latitude first for geographic CRSs under 1.3.0 (overridable), after
which 1.1.1 and 1.3.0 return identical images. The FAO ASIS service used
by the original scripts returned HTTP 502 (temporary server error)
during testing, so the data-valued GeoTIFF path was not checked live.
Live tests run only with `RGEOPROC_NETWORK_TESTS=true`.

## Not proposed as functions

- **Country extraction workflows** (`extractCountry_*.R`, about 15
  scripts). The same chain runs everywhere: clip to a country, fix the
  CRS, reproject, rescale, align to a reference grid. Every step is now
  a single rgeoproc call, so this belongs in a vignette (“harmonising a
  dataset onto a reference grid for one country”) rather than in a
  do-everything function.
- **Urban/rural population split** with GHS-SMOD classes. This is
  [`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md)
  followed by
  [`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md).
  The class codes are specific to the dataset, so it is better as a
  vignette example.
- **NetCDF-to-GeoTIFF conversions** (GLDAS, CRU). Already covered by
  [`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md)
  on a NetCDF subdataset or by
  [`terra::writeRaster()`](https://rspatial.github.io/terra/reference/writeRaster.html).
  One relevant note: GLDAS soil fractions are 0 to 1, so they need
  multiplying by 100 before
  [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md),
  which now says so.
- **Project-specific analysis** (SPI histogram exploration, HCWI
  comparison scripts, OpenStreetMap road extraction from Geofabrik
  extracts). Out of scope for a general geoprocessing package.

## Future developments (not scheduled)

- **Local inertial engine for
  [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md).**
  The validation (`validation/TIER3_REPORT.md`) showed that SIMWE has no
  backwater, so it misses water ponded behind constrictions on valley
  floors and urban terrain, and no SIMWE parameter fixes this. The
  recommended route is the local inertial scheme of Bates et al. (2010,
  <doi:10.1016/j.jhydrol.2010.03.027>), written in C++ through Rcpp and
  offered as an `engine` argument beside SIMWE. It adds no external
  dependency, so it stays CRAN-compatible. The Tier 3 cases are
  ready-made validation, since LISFLOOD-FP uses the same scheme and
  agreed with Itzï at CSI 0.99. SIMWE would remain the fast option for
  freely draining terrain. Calling Itzï instead was considered and set
  aside: it is GPL and a Python dependency, awkward on CRAN.
- **Trace two SIMWE behaviours in the GRASS source (`r.sim.water`).**
  Tier 4 (`validation/TIER4_REPORT.md`) found that `diffusion_coeff`
  changes the mass balance (outflow over rain 1.08 against 1.00 for 0.8
  against 3) even at the default `hmax`, where diffusion should be off,
  and that `hmax` behaves as an on/off switch rather than a gradual
  control. Both are inferred from the runs and not confirmed in the
  code. Worth doing only if the SIMWE engine is developed further.

## Other planned work

- Done in 0.2.0: legacy `f*()` aliases removed; vignette with the
  end-to-end, extremes-to-risk, country-extraction and urban/rural
  examples; GitHub Actions `R CMD check` on Linux, macOS and Windows;
  pkgdown site.
- Done: validation of
  [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
  (section 4, plan in VALIDATION.md). Tier 1
  (`validation/TIER1_REPORT.md`) led to four fixes in the development
  version. Tier 3 (`validation/TIER3_REPORT.md`) restricts its use to
  freely draining terrain. Tier 4 (`validation/TIER4_REPORT.md`) kept
  the defaults.
- CRAN: 0.2.2 was submitted in December 2026 and is in manual review. It
  predates the Tier 1 fixes and the validation section of
  [`?hazard_pluvial_flood`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md),
  so once 0.2.2 is accepted, the next step is a 0.2.3 submission
  carrying both.
