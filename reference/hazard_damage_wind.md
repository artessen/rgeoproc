# Tropical cyclone wind damage (Emanuel sigmoid impact function)

Converts wind speed into a damage fraction with the idealised impact
function proposed by Emanuel (2011), \$\$f = \frac{v_n^3}{1 + v_n^3},
\quad v_n = \frac{\max(V - V\_{thresh}, 0)}{V\_{half} -
V\_{thresh}},\$\$ so that there is no damage below \\V\_{thresh}\\, half
damage at \\V\_{half}\\ and complete damage asymptotically. With
`exposure`, the fraction is multiplied by the exposed value.

## Usage

``` r
hazard_damage_wind(
  wind,
  exposure = NULL,
  v_thresh = 25.7,
  v_half = 74.7,
  output = NULL,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- wind:

  Wind speed in the units of `v_thresh` and `v_half`: numeric vector,
  `SpatRaster` or raster path.

- exposure:

  Optional exposed value, same shape as `wind`.

- v_thresh, v_half:

  Threshold and half-damage wind speeds.

- output:

  Optional output GeoTIFF path when inputs are rasters.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

Damage fraction (0 to 1), or damage in exposure units: a vector, a
`SpatRaster`, or the output path (invisibly) when `output` is given.

## Details

The defaults (\\V\_{thresh} = 25.7\\ m/s, \\V\_{half} = 74.7\\ m/s) are
the uncalibrated global default of Eberenz et al. (2021), for 1-minute
sustained wind speed. \\V\_{half}\\ varies strongly between regions: use
a calibrated value where one exists.

## References

Emanuel, K.: Global warming effects on U.S. hurricane damage, Weather
Clim. Soc., 3, 261-268,
[doi:10.1175/WCAS-D-11-00007.1](https://doi.org/10.1175/WCAS-D-11-00007.1)
, 2011.

Eberenz, S., Lüthi, S. and Bresch, D. N.: Regional tropical cyclone
impact functions for globally consistent risk assessments, Nat. Hazards
Earth Syst. Sci., 21, 393-415,
[doi:10.5194/nhess-21-393-2021](https://doi.org/10.5194/nhess-21-393-2021)
, 2021.

## See also

Other risk:
[`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md)

## Examples

``` r
hazard_damage_wind(c(20, 25.7, 50, 74.7, 100))
#> [1] 0.0000000 0.0000000 0.1087056 0.5000000 0.7771045
```
