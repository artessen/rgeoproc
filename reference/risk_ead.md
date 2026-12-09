# Expected annual damage from return-period damage layers

Integrates damage over annual exceedance probability, cell by cell, with
the trapezoidal rule. Given damages \\D_i\\ for return periods \\T_i\\
(annual exceedance probabilities \\p_i = 1/T_i\\), the expected annual
damage is \$\$EAD = \sum_i \frac{D_i + D\_{i+1}}{2} (p_i - p\_{i+1})\$\$
over consecutive probabilities, plus the optional tail terms below. No
curve is fitted.

## Usage

``` r
risk_ead(
  damage,
  return_periods,
  output = NULL,
  p_zero = NULL,
  tail = c("truncate", "constant"),
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- damage:

  Damage layers, one per return period: a character vector of raster
  paths or a multi-layer `SpatRaster`, in the same order as
  `return_periods`.

- return_periods:

  Return periods in years.

- output:

  Optional output GeoTIFF path.

- p_zero:

  Optional annual exceedance probability at which damage becomes zero
  (must exceed \\1/\min(T)\\).

- tail:

  `"truncate"` or `"constant"`, see Details.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

A `SpatRaster` of expected annual damage, or the output path (invisibly)
when `output` is given. Units are damage units per year.

## Details

Tails are a modelling choice and must be reported with the result:

- **Frequent side.** By default no damage is counted for events more
  frequent than the shortest return period. With `p_zero` (e.g. the
  annual probability of the protection standard), damage is taken to
  fall linearly to zero between the most frequent event and `p_zero`.

- **Rare side.** `tail = "truncate"` (default) counts nothing beyond the
  longest return period, a lower bound. `tail = "constant"` adds
  \\D\_{max} \cdot p\_{min}\\, i.e. holds the damage of the rarest event
  for all rarer events.

## See also

Other risk:
[`hazard_damage_wind()`](https://artessen.github.io/rgeoproc/reference/hazard_damage_wind.md)

## Examples

``` r
d <- terra::rast(nrows = 1, ncols = 1, nlyrs = 3, vals = c(10, 50, 100))
terra::values(risk_ead(d, c(10, 100, 1000)))
#>        ead
#> [1,] 3.375
```
