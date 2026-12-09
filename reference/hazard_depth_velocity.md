# Classify flood hazard from depth and velocity (H1 to H6)

Combines flood depth and flow velocity into the six hazard classes of
the Australian flood-hazard vulnerability curves:

## Usage

``` r
hazard_depth_velocity(depth, velocity)
```

## Arguments

- depth:

  Flood depth in metres: a numeric vector, or a `SpatRaster`.

- velocity:

  Flow velocity in m/s, same shape as `depth`.

## Value

Integer hazard class (0 to 6, `NA` where an input is missing), as a
vector or a `SpatRaster` matching the input.

## Details

- H1: relatively benign flow conditions, no vulnerability constraints.

- H2: unsafe for small vehicles.

- H3: unsafe for all vehicles, children and the elderly.

- H4: unsafe for all people and all vehicles.

- H5: unsafe for all people and vehicles; buildings require special
  engineering design and construction.

- H6: unconditionally dangerous; not suitable for development or
  evacuation access, all building types vulnerable to failure.

Thresholds use depth \\d\\ (m), velocity \\v\\ (m/s) and the product
\\dv\\ (m\\^2\\/s). A cell exceeds H1 when \\d \> 0.3\\ or \\dv \>
0.3\\; H2 when \\d \> 0.5\\ or \\dv \> 0.6\\; H3 when \\d \> 1.2\\ or
\\dv \> 0.6\\; H4 when \\d \> 2\\, \\v \> 2\\ or \\dv \> 1\\; H5 when
\\d \> 4\\, \\v \> 4\\ or \\dv \> 4\\. These match the combined flood
hazard curves of McLuckie et al. (2014), which they attribute to Smith
et al. (2014). Cells with \\d = v = 0\\ get class 0.

## References

McLuckie, D., Babister, M., Smith, G. and Thomson, R.: Updating national
guidance on best practice flood risk management, Floodplain Management
Association National Conference, Deniliquin, Australia, May 2014.

Smith, G. P., Davey, E. K. and Cox, R. J.: Flood hazard, Water Research
Laboratory Technical Report 2014/07, UNSW Australia, 2014.

## See also

Other hazard:
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md),
[`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)

## Examples

``` r
hazard_depth_velocity(c(0, 0.2, 0.4, 1, 3, 5), c(0, 0.5, 0.5, 0.5, 0.5, 0.5))
#> [1] 0 1 2 3 5 6
```
