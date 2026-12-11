# Validation plan for hazard_pluvial_flood()

Plan drafted on 2026-12-09. **Tier 1 was run on 2026-12-09: see
`validation/TIER1_REPORT.md`.** Tier 2 was screened on 2026-12-09 and
dropped as a comparison (no benchmark test has a steady state, see
below). Tiers 3 and 4 have not been run yet.

## What is being validated

[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
wraps GRASS `r.sim.water` (SIMWE; Mitas and Mitasova, 1998,
<doi:10.1029/97WR03347>) and, since 0.2.1, is defined as a
**steady-state** tool: equilibrium water depth, discharge and derived
velocity under a sustained rainfall excess rate. The investigation in
ROADMAP.md (section 4) showed that SIMWE’s approach to steady state is
not a physical hydrograph. The validation therefore targets the steady
state only. Comparing intermediate time steps or storm hydrographs would
test something the function does not claim to do.

The question to answer is: **at equilibrium, does the function reproduce
the depth, extent, discharge and velocity of a reference shallow-water
model, closely enough for hazard classification with
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md)?**

## Tier 1: analytical steady states

Cheap and fully controlled. They run in the package test suite or in
`validation/`.

| Case | Reference solution | Status |
|----|----|----|
| Uniform plane, constant rain | Steady unit discharge (q = r x); depth (h = (q n / )^{3/5}) | **Done** (0.2.1): discharge 80 to 88 % of (r x), depth within 1 % of Manning |
| Tilted V-catchment (two planes draining to a sloping channel) | Steady outflow equals rain times catchment area; classic overland-flow benchmark of Di Giammarco et al. (1996, <doi:10.1016/S0022-1694(96)80014-X>) | **Done**: continuity 0.98 to 1.02 |
| Closed depression on a plane | Ponded volume bounded by [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md) storage; depth consistent with spill level | **Done**: fails by design, no steady state in pits |

**Checks.** Outlet discharge against rain times area. Manning depth
along flow lines. Convergence with grid size (e.g. 20, 10 and 5 m) and
with `nwalkers`. The lateral diffusion loss seen in the 0.2.1 plane test
(12 to 20 % on a 10-cell strip) must be quantified as a function of
strip width and `diffusion_coeff`, and either corrected or documented as
a bias.

## Tier 2: published 2D benchmark data

The Environment Agency benchmark of 2D hydraulic models (Néelz and
Pender, 2013, report SC120002; published on gov.uk with a model-data
archive) provides standard terrain and boundary conditions used by many
modelling packages.

**Screening done on 2026-12-09.** The test specifications were read from
the 2010 technical report (Néelz and Pender, 2010, SC080035/SR2), which
defines the same tests that the 2013 report re-runs (the 2013 report,
also read, gives the same boundary conditions for Tests 2 and 8A and
adds Manning’s n of 0.02 for roads and pavements and 0.05 elsewhere in
Test 8A). Result: **no test has a published equilibrium state that a
steady-state rainfall tool can be compared with.**

| Test | Forcing | Boundaries | Why it does not fit |
|----|----|----|----|
| 1 Disconnected water body | Water level on one edge | Closed elsewhere | No rainfall, volume-driven ponding |
| 2 Filling of floodplain depressions | Inflow hydrograph, 20 m³/s peak, ~85 min | Closed | Final state is volume distribution among 16 closed depressions, the regime where SIMWE has no steady state (Tier 1) |
| 3 Momentum over an obstruction | Inflow, 15 min run | Closed | Transient, momentum-dominated |
| 4 Speed of propagation | Inflow hydrograph | Closed | Tests arrival time, transient by design |
| 5 Valley flooding | Inflow hydrograph | Closed | Transient |
| 6A/6B Dam break | Initial water column | Walls | Transient |
| 7 River and floodplain linking | River inflow and rating curve | 1D-2D link | Needs a 1D channel model |
| 8A Rainfall and point source, urban | 400 mm/h peak over a 3 min base, plus a point inflow | **Closed** | Only rainfall test, but a short burst into a closed domain: the 5 h final state is ponding in low areas, again a pit problem |
| 8B Surcharging sewer | Manhole inflow | Closed | No rainfall |

**Consequence.** Tier 2 as a quantitative comparison is dropped. What
the benchmark still offers is terrain. **Decision (2026-12-09): the Test
5 valley DEM is the Environment Agency terrain for Tier 3**, run with an
open outlet and constant rainfall in both
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
and the reference models. The model data are in
`Benchmarking_Model_Data.zip` (51 MB) on the gov.uk FCERM
research-report page, downloaded on 2026-12-09 to
`/mnt/ssd2tb/rgeoproc/validation/ea_benchmark/` (with the 7.6 MB
`LIT_8570_a3d694.zip`, which holds only the 2013 report and summary).
**That archive contains the 2010 datasets for Tests 1 to 7 only. Test 8A
and 8B data (the Glasgow DEM) are not included**, so the urban terrain
is not available from this source. Usable terrain in the archive: Test 5
(valley, 10 m ASCII grid, 1378 × 1224 cells, British National Grid
coordinates) and Test 2 (synthetic egg box, 2 m grid, 1201 × 1201 cells,
closed depressions, so a pit case).

## Tier 3: model intercomparison at steady state (the core)

Run a full shallow-water model with the same DEM, roughness and constant
rainfall excess until outflow equals inflow, and compare equilibrium
fields.

**Status (2026-12-11): done, see `validation/TIER3_REPORT.md`.** The two
references agree (CSI 0.95 to 1.00). SIMWE meets the acceptance criteria
only on the V-catchment at n 0.03 and 20 or 50 mm/h, and fails on Test 5
(CSI 0.13 to 0.20, depth −80 %) and Rimini (CSI 0.23 to 0.27). The main
cause is the absence of backwater: water ponded upstream of a hydraulic
control, on valley floors and flat urban terrain, is missed. Deviations
from the design below: one seed per configuration on Test 5 and Rimini
(seed spread on the V-catchment under 0.001 in CSI), n 0.03 only on the
real terrains, and Rimini compared at fixed times (60 and 120 min) on
the DTM averaged to 5 m, because it does not approach steady state and
SIMWE at 2 m costs about 0.5 h of wall time per simulated minute. The
spatially varying roughness field and the cross-section discharge metric
were not run.

**Reference models.** Both are open source:

- **Itzï** (Courty et al., 2017, <doi:10.5194/gmd-10-1835-2017>). A 2D
  model built on GRASS GIS, so it reads the same GRASS location and
  inputs with no format conversion. Available on PyPI (version 25.4 at
  the time of writing).
- **LISFLOOD-FP**, inertial formulation (Bates et al., 2010,
  <doi:10.1016/j.jhydrol.2010.03.027>). Widely used for rain-on-grid
  flood mapping. It gives a second, independent reference, so agreement
  is not specific to one solver.

**Terrain cases.**

1.  A synthetic V-catchment (from Tier 1), to separate solver
    differences from terrain effects.
2.  The Rimini LiDAR DTM kept in the legacy archive
    (`r_raster/fRasterHazardPluvialFlood/`), the urban case the original
    prototype targeted.
3.  The Environment Agency Test 5 valley DEM (10 m), chosen in the Tier
    2 screening.

**Design.**

- Rainfall excess: 3 constant rates spanning frequent to extreme,
  e.g. 20, 50 and 100 mm/h, final values to be chosen with you.
- Manning (n): uniform 0.03 and 0.1, plus one spatially varying field
  for the urban case.
- SIMWE ensemble: 10 seeds per configuration, so Monte Carlo spread is
  reported beside the model differences.
- Reference runs continue until the domain outflow is within 1 % of the
  inflow.

**Metrics.** Computed on the steady fields:

- Depth: bias and RMSE in cells wet in either model, at thresholds 0.01,
  0.1 and 0.3 m.
- Extent: critical success index, hit rate and false alarm ratio of the
  wet area at the same thresholds.
- Discharge: relative error of the outlet and of selected
  cross-sections.
- Velocity: bias and RMSE, comparing the derived (Q / (h x)) with the
  reference velocity.
- Hazard: confusion matrix and agreement of the H1 to H6 classes from
  [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md),
  which is the end use.

**Acceptance criteria (proposed, to agree before running).**

- Outlet discharge within 10 % of the reference.
- Critical success index at 0.1 m of at least 0.7.
- Depth bias within 20 % in cells deeper than 0.1 m.
- Hazard class identical in at least 80 % of wet cells, and never more
  than one class apart in at least 95 %.

If the function fails, the report states where (shallow sheet flow,
ponding, channels) rather than tuning `diffusion_coeff` and `hmax` until
the numbers pass.

## Tier 4: sensitivity

One-at-a-time sensitivity of the steady fields to:

- `nwalkers` (0.5 to 4 times the number of cells);
- `diffusion_coeff` (0.8, the GRASS default, to 3);
- `hmax` (0.1 to 0.5 times the cell size);
- grid resolution.

The defaults inherited from the R_raster script (1.5 and a quarter of
the cell size) must be confirmed or changed on this evidence. Tier 3
input: with the default `hmax` diffusion never activates on a 10 m grid.
On the V-catchment `hmax = 0.2` raises CSI from 0.75 to 0.94 but drops
outflow over rain from 1.08 to 0.85, and a larger `diffusion_coeff`
worsens both (`validation/results/tier3_vcatchment_diffusion.txt`). Tier
4 should not try to tune away the backwater limitation, which is
structural.

**Status (2026-12-11): done in slim form on the V-catchment, see
`validation/TIER4_REPORT.md`.** Defaults kept: `hmax` acts as a switch
(no effect above the flow depth, extent gained below it at the cost of
15 to 45 % of the water), `diffusion_coeff` 1.5 likewise, and walker
number has no effect from 5 to 50 per cell. Resolution matters: SIMWE’s
channel depth bias grows from about +12 % at 20 m to +54 % at 5 m for a
20 m wide channel.

## Practicalities

- **Location.** Scripts go in `validation/` in this repository, excluded
  from the package build. Large outputs go to
  `/mnt/ssd2tb/rgeoproc/validation/`, not to the repository.
- **Environments (set up 2026-12-10, temporary).** Everything for the
  reference models lives in `/mnt/ssd2tb/rgeoproc/validation/refmodels/`
  (1.7 GB) and nothing is installed system-wide or in the existing conda
  environments:
  - `env/`: prefix conda environment (conda-forge) with Python 3.13 and
    GRASS 8.5.0, plus Itzï 26.6 from PyPI (GPL-2.0-or-later). The
    package cache is in `pkgs/` and `pipcache/`, not in `~/.miniconda3`.
    Commands run through `envrun.sh`, which sets `PATH`, `PROJ_DATA` and
    `GDAL_DATA` without activating the environment.
  - `build/lisflood`: LISFLOOD-FP 8.3 (GPLv3; Zenodo
    <doi:10.5281/zenodo.13121119>, source in `src/`), CPU build against
    the system compiler, NetCDF, OpenMP and libnuma (no CUDA). The
    source bundles LISFLOOD-FP’s own set-up of Environment Agency Test 5
    (`tests/data/UoS/T06`), reusable for Tier 3.
  - Smoke tests (`smoke/`): LISFLOOD-FP ran its T031 case with the CPU
    inertial (`acceleration`) solver. Itzï on a 1000 × 500 m plane
    (slope 0.01, n 0.03, 50 mm/h) reached steady state within 1 h 15
    min, with outflow equal to rainfall to 0.005 % and mean depth 0.0235
    m against 0.0233 m analytical. An Itzï open boundary (`bctype` 2)
    placed on an upslope edge injected water into the domain, so in Tier
    3 open boundaries go on outlet cells only.
  - Removed on 2026-12-11 after Tier 4, together with every validation
    output on the SSD (`/mnt/ssd2tb/rgeoproc/` no longer exists: Tier 1,
    Tier 3 and Tier 4 outputs and the Environment Agency benchmark data
    in `ea_benchmark/`). The full-output paths quoted in the tier
    reports are therefore historical. Rerunning Test 5 needs the
    benchmark data downloaded again. The summary tables are in
    `validation/results/`. Rerunning the Tier 3 scripts needs the
    environment and the LISFLOOD-FP build rebuilt at the same path.
- **Memory.** Heavy runs go inside a memory-capped cgroup
  (`systemd-run --user --scope -p MemoryMax=...`), after measuring one
  bounded run first.
- **Effort.** Roughly:
  - Tier 1: 1 to 2 days.
  - Tier 2: 1 day to read the report and select tests.
  - Tier 3: 3 to 5 days, dominated by setting up and running the
    reference models.
  - Tier 4: 1 day.

## Outcome and release

A short validation report (`validation/REPORT.md`) with the metrics and
figures. If the acceptance criteria are met, remove the “not yet
validated” note from
[`?hazard_pluvial_flood`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md).
Otherwise, document the regimes in which it should not be used. Either
way, record the result in ROADMAP.md and NEWS.md.

## References

- Bates, P. D., Horritt, M. S. and Fewtrell, T. J.: A simple inertial
  formulation of the shallow water equations for efficient
  two-dimensional flood inundation modelling, J. Hydrol., 387, 33-45,
  <doi:10.1016/j.jhydrol.2010.03.027>, 2010.
- Courty, L. G., Pedrozo-Acuña, A. and Bates, P. D.: Itzï (version
  17.1): an open-source, distributed GIS model for dynamic flood
  simulation, Geosci. Model Dev., 10, 1835-1847,
  <doi:10.5194/gmd-10-1835-2017>, 2017.
- Di Giammarco, P., Todini, E. and Lamberti, P.: A conservative finite
  elements approach to overland flow: the control volume finite element
  formulation, J. Hydrol., 175, 267-291,
  <doi:10.1016/S0022-1694(96)80014-X>, 1996.
- Mitas, L. and Mitasova, H.: Distributed soil erosion simulation for
  effective erosion prevention, Water Resour. Res., 34, 505-516,
  <doi:10.1029/97WR03347>, 1998.
- Néelz, S. and Pender, G.: Benchmarking of 2D hydraulic modelling
  packages, Environment Agency report SC080035/SR2, Bristol, 2010.
- Néelz, S. and Pender, G.: Benchmarking the latest generation of 2D
  hydraulic modelling packages, Environment Agency report SC120002,
  Bristol, 2013 (published on gov.uk; not indexed by Scite, details to
  confirm from the report itself).
