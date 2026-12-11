# Steady-state surface-water flooding with GRASS r.sim.water

Routes a sustained rainfall excess rate over a DEM with the SIMWE
path-sampling model (GRASS `r.sim.water`) until the flow reaches steady
state, and writes the equilibrium water depth, discharge and flow
velocity (as maxima over the run, which converge to the steady state).
The result answers "how deep and fast does surface water get if this
rainfall rate lasts long enough", not "what happens during this storm".

## Usage

``` r
hazard_pluvial_flood(
  dem,
  rain,
  duration,
  out_dir,
  prefix = NULL,
  infiltration = NULL,
  manning = 0.1,
  output_step = 1,
  nwalkers = NULL,
  diffusion_coeff = 1.5,
  hmax = NULL,
  min_depth_velocity = 0.01,
  save_series = FALSE,
  seed = 1,
  ncores = 1,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE,
  verbose = FALSE
)
```

## Arguments

- dem:

  Path to the DEM (projected CRS, metres).

- rain:

  Rainfall intensity in mm/h: a number or a raster path.

- duration:

  Upper bound of the run, in SIMWE minutes (as labelled by
  `r.sim.water`). The run stops earlier at steady state.

- out_dir:

  Output directory.

- prefix:

  Output file name prefix. Defaults to the DEM file name.

- infiltration:

  Infiltration rate in mm/h: `NULL` (none), a number or a raster path.

- manning:

  Manning's roughness: a number or a raster path.

- output_step:

  Interval, in SIMWE minutes, of the time series used for the maxima
  (and written when `save_series = TRUE`). SIMWE does not write its
  final state when writing a time series, so the last output can precede
  the steady state by up to one interval: keep the default of 1. On a
  test plane, a 5-minute interval read 65 % of the steady outflow.

- nwalkers:

  Number of walkers. Defaults to 25 per valid (non-NoData) DEM cell, so
  a DEM with a large NoData area (e.g. a catchment clipped out of its
  bounding box) does not get walkers for cells that carry no water. In
  the Tier 1 validation (VALIDATION.md), the GRASS default of 2 per cell
  overestimated steady depth by about 7 % with 5 % spread between seeds,
  while 25 per cell stayed within about 2 % of the analytical depth. Run
  time grows linearly with the number of walkers.

- diffusion_coeff, hmax:

  SIMWE diffusion constant and threshold water depth (m) for diffusion.
  The defaults (1.5 and a quarter of the cell size) come from the
  R_raster flood modelling script.

- min_depth_velocity:

  Depth (m) below which velocity is set to 0.

- save_series:

  Logical. Also write every time step?

- seed:

  Random seed.

- ncores:

  Number of threads for `r.sim.water`.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

- verbose:

  Logical. Print GDAL progress?

## Value

Invisibly, a named character vector of the written paths (`depth_max`,
`discharge_max`, `velocity_max`, then the series if saved), with
attributes `steady_state` (logical) and `last_minute` (last SIMWE output
time). Depth in m, discharge in m\\^3\\/s, velocity in m/s.

## What SIMWE represents

SIMWE solves the shallow overland flow continuity equation with Manning
flow by releasing walkers weighted by the rainfall excess rate and
accumulating their paths. It accumulates the Manning flux quantity
\\h^{5/3}\\ and reports depth as its 3/5 power, and it moves walkers
with the Manning velocity of a 1 m deep flow. Two consequences follow,
both checked in the GRASS 8.4.2 source and on a synthetic plane:

- **The steady state is consistent.** On a uniform plane, steady
  discharge matched rain times contributing area (80 to 88 %, the
  shortfall being lateral diffusion out of a narrow test strip) and
  depth matched the Manning relation \\h = (q n / \sqrt{S})^{3/5}\\ to
  within 1 %.

- **The approach to steady state is not a physical hydrograph.** Water
  moves too fast in the rising limb, stored volume can exceed the rain
  fallen so far, and output times are iterations times four internal
  time steps. Do not read intermediate time steps as the state of the
  flood at that time, and do not use the result for storms shorter than
  the time runoff needs to cross the area, where it overestimates
  flooding.

The run ends early once all walkers have left the area, i.e. once steady
state is reached; the result then carries `steady_state = TRUE`. If the
run reaches `duration` first, a warning says that steady state was not
confirmed: increase `duration`.

- **Closed depressions never reach steady state.** Walkers that fall
  into a pit never leave, so its depth keeps growing with `duration`,
  past the spill level (in the validation, to 1.2 times the fill depth
  after 480 SIMWE minutes, with a maximum twice the pit depth). On
  terrain with closed depressions the run ends at `duration` with
  `steady_state = FALSE`, and depths inside the depressions are not
  meaningful. Use
  [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md)
  for the ponding depth (filled to the spill level) and read this
  function's results outside them.

## Inputs and derived outputs

Rainfall excess is computed as \\\max(rain - infiltration, 0)\\ in every
cell, and the same infiltration rate is applied by the model to runoff
flowing over each cell. Infiltration is constant, as the steady-state
framing requires; the Green-Ampt conductivity from
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
(cm/h, multiply by 10 for mm/h) is a defensible long-term rate.

Velocity is not a SIMWE output. It is derived as \\v = Q / (h \\ \Delta
x)\\ from discharge \\Q\\, depth \\h\\ and cell width \\\Delta x\\, in
cells deeper than `min_depth_velocity`. Depth and velocity can be
combined with
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md).

SIMWE is a Monte Carlo method: results depend on the number of walkers
and the random seed (set by `seed` for reproducibility). Runtime grows
quickly with grid size: on real terrain at fine resolution it is slower
than the inertial models it might screen for (Environment Agency Test 5
at 10 m: 4 to 8 h on 8 threads, against under 1 h for LISFLOOD-FP).

## Validation and where to use it

The function was compared with two inertial shallow-water models
(LISFLOOD-FP 8.3 and Itzi 26.6), which agree with each other on every
case (`validation/TIER3_REPORT.md` in the source repository).

- **Use it** for steady sheet and channel flow on terrain that drains
  freely: hillslopes and incised channels without closed depressions,
  flat reaches or hydraulic controls downstream. On a tilted V-catchment
  at Manning's n 0.03 and 20 or 50 mm/h it met all acceptance criteria
  (critical success index at 0.1 m of 0.76 to 0.93, hazard class
  identical in 99 % of wet cells), with channel depth about 15 to 20 %
  too high. The channel bias depends on resolution: on the same terrain
  it was +12 to +13 % with 20 m cells and +53 to +55 % with 5 m cells,
  so a finer grid does not bring the result closer to an inertial model.

- **Do not use it** on valley floors, floodplains, urban terrain or
  anywhere water ponds or backs up. SIMWE moves water down the terrain
  gradient and has no backwater, so water ponded upstream of a
  constriction is missed: on the Test 5 valley it found 0.13 to 0.20 of
  the reference flood extent at 0.1 m (depth about 80 % too low), and on
  an urban LiDAR DTM (Rimini, 5 m) 0.23 to 0.27. Use an inertial model
  there, and
  [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md)
  for ponding in closed depressions.

- Changing `hmax` or `diffusion_coeff` does not remove this limitation:
  values that widen the flood extent also lose water through the domain
  edges (sensitivity study in `validation/TIER4_REPORT.md`).

## See also

Other grass:
[`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md),
[`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md),
[`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)

Other hazard:
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md),
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs GRASS GIS (>= 8) and the rgrass package
dem <- system.file("extdata", "dem.tif", package = "rgeoproc")
res <- hazard_pluvial_flood(dem, rain = 50, duration = 120, out_dir = tempfile(),
                            output_step = 10)
attr(res, "steady_state")
} # }
```
