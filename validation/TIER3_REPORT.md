# Tier 3 validation report: intercomparison with Itzï and LISFLOOD-FP

Run between 2026-12-09 and 2026-12-11 with GRASS GIS 8.4.2 for `hazard_pluvial_flood()` (rgeoproc development version after 0.2.2), LISFLOOD-FP 8.3 (CPU inertial solver) and Itzï 26.6 on GRASS 8.5.0. Scripts are in this folder (`tier3_*.R`), summary tables in `results/`, and full outputs on the workstation in `/mnt/ssd2tb/rgeoproc/validation/tier3/` (removed on 2026-12-11, see `../VALIDATION.md`). The plan and acceptance criteria are in `../VALIDATION.md`.

## Summary

The two reference models agree with each other on every case (CSI at 0.1 m of 0.95 to 1.00, depth bias within 2 %, hazard class identical in 97 to 100 % of wet cells), so the differences below are attributable to `hazard_pluvial_flood()` and not to the choice of reference.

| Case | SIMWE CSI at 0.1 m | SIMWE depth bias (cells > 0.1 m) | Hazard class identical / within one | Verdict |
|---|---|---|---|---|
| V-catchment, n 0.03 (20 / 50 / 100 mm/h) | 0.93 / 0.76 / 0.58 | +13 % / +4 % / −7 % | 0.99 / 1.00 | **Pass** at 20 and 50 mm/h, CSI fails at 100 mm/h |
| V-catchment, n 0.1 (20 / 50 / 100 mm/h) | 0.65 / 0.50 / 0.39 | −2 % / −11 % / −16 % | 0.99 / 1.00 | **Fail** on CSI, depth and hazard pass |
| EA Test 5 valley, 10 m, n 0.03 (20 / 50 / 100 mm/h) | 0.13 / 0.16 / 0.20 | −81 % / −79 % / −76 % | 0.47 to 0.50 / 0.55 to 0.58 | **Fail** |
| Rimini, 5 m, n 0.03, 50 mm/h, fixed time (60 / 120 min) | 0.27 / 0.23 | −40 % / −55 % | 0.84 to 0.87 / 0.92 (60 min) | **Fail** |

Acceptance criteria (CSI ≥ 0.7, depth bias within 20 %, hazard identical in ≥ 80 % and within one class in ≥ 95 % of wet cells) are met only on the smooth V-catchment with low roughness and moderate rain. The function is not validated as a general pluvial hazard model. Its use should be restricted to the regime described under "Where the function can be used".

## Reference runs

- **Steady state.** On the V-catchment both references reach outflow equal to rain (1.000). On Test 5 they reach 0.982 to 0.984 of the rain after 28, 18 and 14 h for 20, 50 and 100 mm/h, the remainder being stored in closed depressions. Rimini does not approach steady state in any practical run length (0.21 of the rain leaves after 2 h), so it is compared at fixed times.
- **LISFLOOD-FP stability.** All runs use CFL 0.5. A 36 h run on Test 5 at 20 mm/h (`tier3_t5_measure2.R`) stayed stable (minimum time step 0.44 s), with outflow over rain at 0.980 to 0.982 from 30 h and a volume error that grows after about 34 h, which set the 28 h reference duration.
- **Velocity artefacts.** LISFLOOD-FP face velocities averaged to nearly dry cells (depth under 1 cm) reach thousands of m/s (3,053 m/s on Test 5), and a few dozen shallow wet cells exceed 10 m/s (up to 460 m/s). SIMWE has its own outliers in deep pits (1,506 cells above 10 m/s on Test 5 at 50 mm/h, up to 105 m/s). The comparison therefore sets velocity to zero below 1 cm depth and reports the median absolute velocity difference beside bias and RMSE. Where both references are wet, their velocities agree within 0.03 m/s at the median.
- **Max versus state.** SIMWE exports maxima over the run, the references the state at the end. On Rimini the LISFLOOD-FP maximum over [0, T] equals its state at T (CSI 1.000, depth difference under 0.1 %), so filling is monotonic and the comparison is fair.

## Findings

### SIMWE has no backwater (main limitation)

On Test 5 the reference depth of 0.1 m or more covers 64,000 to 82,000 cells, SIMWE only 9,600 to 18,500. At 50 mm/h only 13,800 of the 73,300 reference-wet cells are in closed depressions. The rest lie on the valley floor at a median depth of 1.3 m, with a water surface nearly flat (slope 0.0004) above terrain sloping at 0.0076: water ponded upstream of a downstream hydraulic control. SIMWE moves water down the terrain gradient and cannot represent ponding behind a constriction, so it averages 0.13 m on these cells. The same mechanism shows on the V-catchment at small scale (the bank cell beside the channel holds 0.023 m in SIMWE against 0.070 m in both references) and on Rimini, where flat streets and squares pond in the references. This is a property of the method, not of the parameters, and is the reason for the failure on both real terrains.

### Slow convergence outside depressions

The Tier 1 finding that closed depressions never become steady extends to their surroundings. On Test 5 at 20 mm/h the water volume outside the depression mask was still rising by 6 to 8 % per 200 SIMWE minutes between minutes 1,000 and 1,600 of a 1,680-minute run (flood extent between snapshots stable, CSI 0.95 to 0.99). A 600-minute run, the first design, was far from converged. SIMWE durations were therefore set equal to the reference durations (1,680, 1,080 and 840 minutes).

### Channel and bank on the V-catchment

SIMWE matches the hillslope sheet flow. In the channel it is 15 to 22 % too deep and its velocity about 21 % high, and lateral spreading onto the banks is missing. With the default `hmax` (a quarter of the cell size, 2.5 m at 10 m) diffusion never activates. A sweep (`tier3_vcatchment_diffusion.R`, `results/tier3_vcatchment_diffusion.txt`) shows that `hmax = 0.2` raises CSI from 0.75 to 0.94 but lowers outflow over rain from 1.08 to 0.85, and that a larger `diffusion_coeff` worsens both. No setting improves extent without losing mass. This goes to Tier 4.

The lower CSI at n 0.1 (0.39 to 0.65) has the same cause. Rougher flow is deeper (0.40 to 0.56 m in the channel at 50 and 100 mm/h), and the references spread it sideways onto one to three bank cells on each side (0.19 to 0.33 m in the first bank cell). SIMWE keeps it in the two channel cells, which are 22 to 30 % too deep, and leaves the banks at 0.05 to 0.07 m. Hillslope depths agree (0.042 against 0.045 m at 50 mm/h). Lateral spreading driven by the water-surface gradient is the same missing physics as backwater, so the misses grow with depth: 46 cells at n 0.03 and 174 at n 0.1 (50 mm/h), 288 at n 0.1 and 100 mm/h.

### Monte Carlo spread is negligible

On the V-catchment the spread over 10 seeds is under 0.001 in CSI and 0.0005 in outflow over rain, so Test 5 and Rimini were run with one seed per configuration.

### Cost

- **Test 5 (10 m, 306,757 cells), 8 threads on a shared machine:** SIMWE 4.3 to 8.5 h per rain rate. LISFLOOD-FP 26 to 45 min and Itzï 2.8 to 6.9 h for the same simulated durations.
- **Rimini at 2 m (1.29 M cells), 2 threads:** SIMWE 4.8 h for 10 simulated minutes (32 M walkers). LISFLOOD-FP 69 min for 2 h simulated, Itzï 68 min for 1 h.
- **Rimini at 5 m (208,744 cells):** SIMWE 9 and 17 min for 60 and 120 minutes. LISFLOOD-FP 1 and 3 min, Itzï 2 and 5 min.

On real terrain at fine resolution SIMWE is slower than the inertial references it is meant to screen for, so its speed advantage holds only on small or smooth domains.

## Where the function can be used

Steady-state sheet and channel flow on terrain that drains freely: hillslopes and incised channels without closed depressions, flat reaches or hydraulic controls downstream, at moderate rain and low roughness. Even there, channel depth carries a bias of about +15 to +20 %, which is within the tolerance of a hazard class (identical class in 99 % of wet cells on the V-catchment). It should not be used for valley floors, floodplains, urban terrain, or anywhere water ponds or backs up. For those, use an inertial model (LISFLOOD-FP or Itzï) and `raster_depressions()` for ponding in pits.

## Details

| Script | Case | Results |
|---|---|---|
| `tier3_vcatchment.R` | V-catchment, 10 m, 3 rain rates × 2 roughness values, 10 seeds | `results/tier3_vcatchment_runs.csv`, `results/tier3_vcatchment_metrics.csv` |
| `tier3_vcatchment_diffusion.R` | `hmax` × `diffusion_coeff` sweep at 50 mm/h, n 0.03 | `results/tier3_vcatchment_diffusion.txt` |
| `tier3_terrain.R` | Test 5 and Rimini 2 m terrains with a NoData margin | (terrain on the SSD) |
| `tier3_t5_matrix.R` | Test 5, 10 m, 3 rain rates, n 0.03, references to steady state | `results/tier3_t5_runs.csv`, `results/tier3_t5_metrics.csv` (all cells and with closed depressions excluded) |
| `tier3_rimini_timing.R` | Rimini 2 m cost measurement | (log on the SSD, figures above) |
| `tier3_rimini5m.R` | Rimini 5 m, 50 mm/h, n 0.03, fixed times 60 and 120 min | `results/tier3_rimini5m_metrics.csv` |

The 5 m Rimini DEM is the 2 m DTM block-averaged onto a 5 m grid whose corners are multiples of 5 m. A grid with stretched cells (4.998 m) or a fractional origin is not reproduced exactly by LISFLOOD-FP's single-precision ASCII output, and the masks then fail.

Not covered here: the spatially varying roughness field for the urban case and the cross-section discharge metric of the plan. On Test 5 and Rimini the outlet discharge of SIMWE was not reconstructed, because water leaves through every edge cell.
