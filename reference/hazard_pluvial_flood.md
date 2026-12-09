# Simulate pluvial (surface water) flooding with GRASS r.sim.water

Routes rainfall excess over a DEM with the SIMWE path-sampling model
(GRASS `r.sim.water`) and writes the maximum water depth, maximum
discharge and maximum flow velocity over the simulation, and optionally
the full time series.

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
  output_step = 10,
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

  Simulated time in minutes.

- out_dir:

  Output directory.

- prefix:

  Output file name prefix. Defaults to the DEM file name.

- infiltration:

  Infiltration rate in mm/h: `NULL` (none), a number or a raster path.

- manning:

  Manning's roughness: a number or a raster path.

- output_step:

  Interval, in minutes, of the time series used for the maxima (and
  written when `save_series = TRUE`).

- nwalkers:

  Number of walkers. Defaults to twice the number of cells (the GRASS
  default); fewer walkers run faster with more noise.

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
`discharge_max`, `velocity_max`, then the series if saved). Depth in m,
discharge in m\\^3\\/s, velocity in m/s.

## Details

Rainfall excess is computed as \\\max(rain - infiltration, 0)\\ in every
cell, and the same infiltration rate is applied by the model to runoff
flowing over each cell. Infiltration is constant in time, so the decline
of infiltration capacity during an event (e.g. Green-Ampt behaviour) is
not represented;
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
conductivity (cm/h, multiply by 10 for mm/h) is a defensible constant
rate.

Velocity is not a SIMWE output. It is derived per time step as \\v = Q /
(h \\ \Delta x)\\ from discharge \\Q\\, depth \\h\\ and cell width
\\\Delta x\\, in cells deeper than `min_depth_velocity`, so it is an
approximation. Depth and velocity can be combined with
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md).

SIMWE is a Monte Carlo method: results depend on the number of walkers
and the random seed (set by `seed` for reproducibility). Runtime grows
quickly with grid size and simulated duration.

## Experimental, known issue

This function is experimental and warns once per session. It is tested
for output structure, reproducibility and infiltration on synthetic
terrain, but it fails a mass-balance check and is not validated against
a reference flood simulation, so do not use its depths quantitatively
yet. With GRASS 8.4.2, on a gentle synthetic plane under 60 mm/h of
rain, the mean water depth reported at the 4-minute output (14 mm)
exceeded the rain fallen by then (4 mm), and the excess shrank over
time. Output times are also rounded to multiples of the internal SIMWE
time step, and some runs stopped writing output after 15 simulated
minutes regardless of `niterations`; the function warns when the last
output falls short of `duration`. Whether this comes from the GRASS
version or from how SIMWE reports time and depth is unresolved.

## See also

Other grass:
[`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md),
[`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md),
[`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)

Other hazard:
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md),
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
