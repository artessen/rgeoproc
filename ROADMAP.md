# Roadmap

Planned work after rgeoproc 0.1.0. The prototypes below exist in the private R_raster archive and were left out of 0.1.0 because they are incomplete or are analysis scripts rather than reusable functions.

## Development prototypes

| Prototype | Purpose | State in R_raster | What it needs before inclusion |
|---|---|---|---|
| `fRasterHazardPluvialFlood_DEVELOP.R` | Pluvial flood depth and velocity from a DEM, rainfall and soil maps with GRASS `r.sim.water`, with Green-Ampt infiltration | Prototype, depends on `rgrass7`, test data (Rimini LiDAR, ERA5 rainfall) kept alongside | Port to `rgrass`, separate infiltration (reuse `soil_green_ampt()`) from routing, define inputs and units, a small synthetic test case, validation against a reference run |
| `fRasterFitFunction_DEVELOP.R` | Per-cell fitting of damage or response functions (e.g. expected annual damage) across a raster stack | Prototype with many dependencies (`drc`, `aomisc`, `mosaic`, `nlme`, `rasterVis`) | Choose one fitting back end, express as a `terra::app()` call, document the functional forms, drop plotting dependencies |
| `GRASSFloodHazardModelling.R` | Script driving GRASS flood simulations and animations | Analysis script with hard-coded paths | Fold the reusable part into the pluvial flood function above, leave plotting out |

## Scripts not ported

`fComputeLineDensity.R`, `fCreateGPKG.R`, `fCreateNetCDF.R`, `fVectorGetOSMdata.R`, `fWMStoTIFF.R`, `fNetCDFClip_RUN.R`, `fRasterMosaic_Loop.R` and `fNetCDFClip_gdalrasterize.R` are run scripts or superseded variants. Candidates for future functions: a WMS-to-GeoTIFF downloader (`fWMStoTIFF.R`, via `gdal_translate` on a WMS XML description) and an OpenStreetMap extractor (`fVectorGetOSMdata.R`, via `osmdata`).

## Other planned work

- Open questions on the Green-Ampt parameter table (see PORTING.md) resolved and documented.
- A vignette with an end-to-end example (clip, align, zonal statistics).
- `pkgdown` site and GitHub Actions `R CMD check` on Linux, macOS and Windows.
- Consider CRAN submission once the API settles (needs a CRAN-compatible maintainer email).
