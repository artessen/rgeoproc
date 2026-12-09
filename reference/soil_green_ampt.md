# Green-Ampt infiltration parameters from soil texture

Classifies each cell into the twelve USDA texture classes from its clay,
sand and silt content (with 'soiltexture') and assigns the class
Green-Ampt parameters, averaging over classes when a cell lies on a
class boundary. Three GeoTIFFs are written:

## Usage

``` r
soil_green_ampt(
  clay,
  sand,
  silt,
  prefix,
  gdal_options = gdal_co(predictor = 3),
  overwrite = FALSE
)
```

## Arguments

- clay, sand, silt:

  Paths to rasters on the same grid with clay, sand and silt content in
  percent (0 to 100). Each cell is rounded and adjusted to sum to 100.

- prefix:

  Output path prefix.

- gdal_options:

  GDAL creation options, see
  [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md).

- overwrite:

  Logical. Replace `output` if it exists?

## Value

The three output paths, invisibly.

## Details

- `<prefix>_GreenAmpt_Kappa.tif`: Green-Ampt hydraulic conductivity,
  cm/h.

- `<prefix>_GreenAmpt_Psi.tif`: wetting front soil suction head, cm.

- `<prefix>_GreenAmpt_Theta.tif`: effective porosity, m\\^3\\/m\\^3\\.

The values are the texture-class means of Rawls et al. (1983). Kappa is
their Green-Ampt hydraulic conductivity for the wetted zone, not the
saturated conductivity: for most classes it is about half of the
saturated value tabulated elsewhere (e.g. 11.78 against 23.56 cm/h for
sand). Theta is the effective porosity (total porosity minus residual
water content), so the initial moisture deficit is Theta minus the
initial effective water content. Rawls et al. give no silt class, so
silt takes the silt loam values. All three rasters are held in memory.

## References

Rawls, W. J., Brakensiek, D. L. and Miller, N.: Green-Ampt infiltration
parameters from soils data, J. Hydraul. Eng., 109, 62-70, 1983.

## See also

Other hazard:
[`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md),
[`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
