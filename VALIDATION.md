# Validation plan for hazard_pluvial_flood()

Plan drafted on 2026-12-09. **Tier 1 was run on 2026-12-09: see
`validation/TIER1_REPORT.md`.** Tiers 2 to 4 have not been run yet.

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
Pender, 2013, report SC120002; published on gov.uk with a 51 MB
model-data archive) provides standard terrain and boundary conditions
used by many modelling packages. Before any use, read the technical
report to identify which tests involve rainfall or depression filling,
and whether their published results include an equilibrium state that a
steady-state tool can be compared with (TODO-verify test numbers and
specifications). Tests whose results are only transient are out of
scope.

## Tier 3: model intercomparison at steady state (the core)

Run a full shallow-water model with the same DEM, roughness and constant
rainfall excess until outflow equals inflow, and compare equilibrium
fields.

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
3.  One terrain from the Environment Agency benchmark data, if Tier 2
    finds a suitable test.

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
the cell size) must be confirmed or changed on this evidence.

## Practicalities

- **Location.** Scripts go in `validation/` in this repository, excluded
  from the package build. Large outputs go to
  `/mnt/ssd2tb/rgeoproc/validation/`, not to the repository.
- **Environments.** Itzï goes in a new, dedicated Python environment,
  leaving the existing ones untouched. LISFLOOD-FP is built from its
  public source. Downloading the Environment Agency archive (51 MB) and
  installing these tools need your go-ahead at the time.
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
- Néelz, S. and Pender, G.: Benchmarking the latest generation of 2D
  hydraulic modelling packages, Environment Agency report SC120002,
  Bristol, 2013 (published on gov.uk; not indexed by Scite, details to
  confirm from the report itself).
