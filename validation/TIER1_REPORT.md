# Tier 1 validation report: analytical steady states

Run on 2026-12-09 with GRASS GIS 8.4.2 on Ubuntu 26.04, rgeoproc development version after 0.2.2. Scripts are in this folder (`tier1_*.R`), summary tables in `results/`, and full outputs on the workstation in `/mnt/ssd2tb/rgeoproc/validation/tier1/` (removed on 2026-12-11, see `../VALIDATION.md`). The plan is in `../VALIDATION.md`.

## Summary

| Check | Result | Verdict |
|---|---|---|
| Steady depth against the analytical kinematic-wave depth (uniform plane, 50 m above the outlet) | 0.0198 to 0.0204 m simulated against 0.0200 m analytical, at 5, 10 and 20 m cells and 25 to 400 walkers per cell | **Pass** (within 2 %) |
| Continuity on a wide plane (outflow / rain x contributing area) | 0.967 (20 m), 0.971 (10 m), 0.983 (5 m) | **Pass**, small loss through the open side edges |
| Continuity on narrow strips | 0.71 for a 50 m strip, 0.45 with `diffusion_coeff = 3` | **Limitation**: lateral diffusion leaks water out of open side boundaries |
| Continuity on the tilted V-catchment | 0.98 (10 m) and 1.02 (20 m), 3 seeds each, seed spread under 0.1 % | **Pass** within the ±2 % accuracy of the flux reconstruction |
| Closed depression | Pit depth grows with run length, past the spill level: 0.24, 0.53 and 1.21 times the fill depth after 30, 120 and 480 minutes, maximum 2.0 m in a 1 m pit | **Fail by design**: no steady state in closed depressions |
| Walker number | GRASS default (2 per cell): depth +7 %, seed spread 5 %; 25 per cell and above: within 2 %, spread 0.3 to 2 % | Default changed to 25 per cell |
| Output interval | With a 5-minute `output_step`, the last output preceded the steady state and read 65 % of the steady outflow; 1 minute matches the final state | Default changed to 1 minute |
| Manning relation \(h = (q n / \sqrt{S})^{3/5}\) | Exact (ratio 1.000) | **Not evidence**: SIMWE derives depth and discharge from the same accumulated quantity, so this holds by construction |

## Defects found and fixed in the function

These changes are in the development version (after 0.2.2) and are not in the version submitted to CRAN:

1. **Missing outer ring of cells.** `r.slope.aspect` leaves the derivatives of the outermost cells NULL, so SIMWE dropped them: no rain was generated there and the outlet row returned no discharge. The function now calls `r.slope.aspect -e`.
2. **Final state not written.** With time-series output, SIMWE never writes its final state, so the maxima came from the last scheduled output, up to one `output_step` before steady state. The default `output_step` is now 1 minute, and the help page explains the effect.
3. **Too few walkers by default.** The GRASS default of 2 walkers per cell biased steady depth by about 7 %. The default is now 25 per cell.
4. **Steady-state flag off by one.** A run that used its full duration ends one minute short of it and was flagged as steady. The flag now requires a margin of two output steps.

## Findings that limit use

- **Closed depressions.** SIMWE's walkers never leave a pit, so depth there grows without bound and the run never becomes steady. The function now reports `steady_state = FALSE` on such terrain, because the run reaches `duration`. Depths inside depressions should not be used: `raster_depressions()` gives the ponding depth to the spill level. On urban LiDAR terrain, which is full of closed depressions, this is the main obstacle to using the function as a hazard map. Tier 3 has to test it directly.
- **Open boundaries.** All domain edges are open, and diffusion moves water sideways. On narrow domains (a few tens of cells across) this loses a significant fraction of the water. On the V-catchment, open edges also let 11 to 26 % of the runoff leave along the planes' southern edge instead of through the channel, unlike the original benchmark, which closes those edges. Clip the DEM well beyond the area of interest, or pad it.
- **Diffusion.** Higher `diffusion_coeff` increases the edge losses (strip of 50 m: 0.84, 0.71 and 0.45 continuity at 0.8, 1.5 and 3). The inherited default of 1.5 is kept until Tier 4.

## Details

### Uniform plane (`tier1_plane.R`, `results/tier1_plane.csv`)

The plane is 300 m long at slope 0.02, with Manning's n of 0.05, rain of 60 mm/h and 10 m cells. Its width was varied (50, 100, 200 and 400 m) together with `diffusion_coeff` (0.8, 1.5 and 3). Continuity is measured one row above the outlet; the outlet row itself reads about 3 % lower. All runs reached steady state within 10 SIMWE minutes.

### Tilted V-catchment (`tier1_vcatchment.R`, `tier1_vcatchment_flux.R`)

The geometry follows Di Giammarco et al. (1996), as reproduced in two open papers (doi:10.3390/w16111528 and doi:10.3390/land12030697):

- two planes, each 800 m by 1000 m;
- a 20 m channel between them;
- cross slope 0.05 and longitudinal slope 0.02;
- Manning's n of 0.015 on the planes and 0.15 in the channel;
- rain at 10.8 mm/h, held constant here.

The expected steady outflow is 4.86 m³/s. Discharge maps store the flux magnitude, so outflow across the southern edge was computed with the southward component from the local aspect. That reconstruction is only accurate to about ±2 %, which is why 10 m and 20 m bracket 1.

### Closed depression (`tier1_depression.R`)

A 50 m by 50 m pit, 1 m deep, sits on the uniform plane, with fill depths from `raster_depressions()` (mean 0.4 m). The run length was varied between 30, 120 and 480 SIMWE minutes.

### Convergence (`tier1_convergence.R`, `results/tier1_convergence.csv`)

The convergence runs use a plane 400 m wide and 300 m long, with three seeds per configuration.

- **Grid size:** 20, 10 and 5 m cells, at 200 walkers per cell.
- **Walker number:** 2, 5, 10, 25, 50, 100 and 400 walkers per cell, on 10 m cells.

## Implications for Tiers 2 to 4

- **Tier 3:** compare the models with depressions both included and excluded (masked with `raster_depressions()`), and pad domains to keep edge losses out of the area compared.
- **Tier 4:** confirm the defaults of `diffusion_coeff` and `hmax` against edge losses and against the Tier 3 differences.
