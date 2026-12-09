# rgeoproc 0.1.0

- First release as an R package, porting the R_raster script collection (37 functions) to `sf`, `terra` and `rgrass`. See PORTING.md for behaviour changes and bugs fixed.
- `soil_green_ampt()`: the silt texture class now takes the silt loam Green-Ampt parameters; R_raster assigned it the sand values.
- Documentation of `soil_green_ampt()` corrected (conductivity in cm/h is the Green-Ampt wetted-zone value of Rawls et al. 1983, not the saturated one; suction head in cm) and full references added to `hazard_depth_velocity()`.
- Legacy `f*()` names kept as deprecated wrappers, to be removed in 0.2.0.
