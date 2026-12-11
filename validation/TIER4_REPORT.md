# Tier 4 validation report: sensitivity on the V-catchment (slim)

Run on 2026-12-11 with GRASS GIS 8.4.2, rgeoproc development version after 0.2.2. Script `tier4_vcatchment.R`, table `results/tier4_vcatchment.csv`. Tier 3 (`TIER3_REPORT.md`) showed that the failures on real terrain come from the missing backwater, which no parameter removes, so Tier 4 was cut to one terrain: the 10 m V-catchment at 50 mm/h, Manning's n 0.03 and 0.1, one seed. Each factor was varied one at a time around the defaults (`hmax` = a quarter of the cell size, `diffusion_coeff` = 1.5, 25 walkers per valid cell, 10 m cells). The reference is the Tier 3 Itzï run at 10 m, and a LISFLOOD-FP run at 5 and 20 m.

## Summary

| Factor | Values | Effect | Decision |
|---|---|---|---|
| `hmax` | 0.2, 0.5, 1, 2.5, 5 m | None at or above the flow depth (0.5 m at n 0.03, 1 m at n 0.1). Below it, diffusion switches on: CSI at 0.1 m rises (0.75 to 0.94 at n 0.03, 0.50 to 0.82 at n 0.1) but outflow over rain falls to 0.55 to 0.85, so water is lost | **Keep** a quarter of the cell size |
| `diffusion_coeff` | 0.8, 1.5, 3 | No effect on extent at n 0.03. At n 0.1, a value of 3 raises CSI from 0.50 to 0.87 but outflow over rain falls from 1.02 to 0.76 | **Keep** 1.5 |
| Walkers per cell | 5, 10, 25, 50 | No effect on any metric (CSI identical, outflow over rain within 0.002). Run time scales with the number of walkers (4 to 22 s) | **Keep** 25: Tier 1 showed a 7 % depth bias at 2 per cell on a plane, and 25 is cheap |
| Resolution | 5, 10, 20 m | Strong. The channel is 20 m wide, so it spans 4, 2 and 1 cells. SIMWE concentrates flow in the channel cells, and its channel depth bias grows as cells get finer: +12 to +13 % at 20 m, +15 to +22 % at 10 m, +53 to +55 % at 5 m. CSI at 0.1 m falls from 1.00 (20 m) to 0.75 (10 m) to 0.55 (5 m) at n 0.03 | **Document**: results depend on how many cells span the channel |

No setting improves the flood extent without losing mass. Where extent improves, it does so by letting diffusion spread water that then leaves through the open side edges (the Tier 1 edge loss). Mass conservation takes precedence, so the defaults stay.

## Details

- **`hmax` acts as a switch, not a dial.** In these runs diffusion has an effect only when `hmax` is below the flow depth, consistent with diffusion acting where depth exceeds `hmax` (inferred from the results, not traced in the GRASS source). At the default (2.5 m on a 10 m grid) no cell is that deep. From 0.5 m up, every result is identical, as it is from 1 m up at n 0.1, because the deepest flow is 0.24 and 0.48 m respectively.
- **`diffusion_coeff` changes mass with diffusion nominally off.** It changes outflow over rain at the default `hmax` (1.08, 1.08 and 1.00 for 0.8, 1.5 and 3 at n 0.03). SIMWE therefore uses it beyond the `hmax` switch, a mechanism not traced in the GRASS source.
- **Walker number.** On this smooth terrain the steady fields converge at 5 walkers per cell. The 25 per cell default is kept for rougher terrain, where Tier 1 showed walker noise.
- **Resolution.** Bank cells stay at 0.022 to 0.058 m in SIMWE against 0.059 to 0.274 m in the reference at every resolution. The lateral-spreading deficit therefore holds at every resolution, and only the channel bias moves. The perfect CSI at 20 m is a property of the coarse grid (one cell spans the whole channel) and not agreement.

## Consequences for use

The help page's statement on channel depth bias now carries the resolution dependence. On this geometry the channel bias was smallest when a single cell spanned the channel and grew as finer cells resolved it, because SIMWE concentrates the flow instead of spreading it across the channel and onto the banks. This is one geometry, so treat it as a caution rather than a rule: refining the grid does not make SIMWE converge towards the inertial models, and channel depths should be checked against a reference where they matter.
