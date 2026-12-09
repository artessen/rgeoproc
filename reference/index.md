# Package index

## Raster operations

- [`raster_align()`](https://artessen.github.io/rgeoproc/reference/raster_align.md)
  : Align a raster to the grid of a reference raster
- [`raster_assign_crs()`](https://artessen.github.io/rgeoproc/reference/raster_assign_crs.md)
  : Assign a CRS to a raster without reprojecting it
- [`raster_calc()`](https://artessen.github.io/rgeoproc/reference/raster_calc.md)
  : Conditional raster calculator
- [`raster_centroids()`](https://artessen.github.io/rgeoproc/reference/raster_centroids.md)
  : Extract raster cell centres as points
- [`raster_clip()`](https://artessen.github.io/rgeoproc/reference/raster_clip.md)
  : Clip a raster to a polygon layer
- [`raster_compress()`](https://artessen.github.io/rgeoproc/reference/raster_compress.md)
  : Compress a raster file
- [`raster_fill_gaps()`](https://artessen.github.io/rgeoproc/reference/raster_fill_gaps.md)
  : Fill NoData gaps by neighbourhood interpolation
- [`raster_from_wms()`](https://artessen.github.io/rgeoproc/reference/raster_from_wms.md)
  : Download a WMS layer as a GeoTIFF
- [`raster_grid()`](https://artessen.github.io/rgeoproc/reference/raster_grid.md)
  : Extract the raster grid as polygons
- [`raster_mask_binary()`](https://artessen.github.io/rgeoproc/reference/raster_mask_binary.md)
  : Create a binary data mask from a raster
- [`raster_mosaic()`](https://artessen.github.io/rgeoproc/reference/raster_mosaic.md)
  : Mosaic several rasters into one file
- [`raster_nodata_to_value()`](https://artessen.github.io/rgeoproc/reference/raster_nodata_to_value.md)
  : Replace NoData cells by a value
- [`raster_overlay()`](https://artessen.github.io/rgeoproc/reference/raster_overlay.md)
  : Overlay rasters, filling gaps in order of priority
- [`raster_polygonize()`](https://artessen.github.io/rgeoproc/reference/raster_polygonize.md)
  : Polygonise a raster
- [`raster_rasterize()`](https://artessen.github.io/rgeoproc/reference/raster_rasterize.md)
  : Rasterise a vector layer on the grid of a reference raster
- [`raster_reclassify()`](https://artessen.github.io/rgeoproc/reference/raster_reclassify.md)
  : Reclassify raster values
- [`raster_reproject()`](https://artessen.github.io/rgeoproc/reference/raster_reproject.md)
  : Reproject a raster
- [`raster_rescale()`](https://artessen.github.io/rgeoproc/reference/raster_rescale.md)
  : Resample a raster by a scale factor
- [`raster_tiles()`](https://artessen.github.io/rgeoproc/reference/raster_tiles.md)
  : Split a raster into tiles
- [`raster_to_xyz()`](https://artessen.github.io/rgeoproc/reference/raster_to_xyz.md)
  : Convert a raster to an XYZ or CSV table
- [`raster_value_to_nodata()`](https://artessen.github.io/rgeoproc/reference/raster_value_to_nodata.md)
  : Set cells of a given value to NoData
- [`gdal_co()`](https://artessen.github.io/rgeoproc/reference/gdal_co.md)
  : Default GDAL creation options for GeoTIFF outputs

## Vector operations

- [`vector_fill_missing()`](https://artessen.github.io/rgeoproc/reference/vector_fill_missing.md)
  : Fill missing attribute values from neighbouring polygons
- [`vector_fix_geometry()`](https://artessen.github.io/rgeoproc/reference/vector_fix_geometry.md)
  : Repair invalid geometries
- [`vector_line_density()`](https://artessen.github.io/rgeoproc/reference/vector_line_density.md)
  : Line length or density per raster cell
- [`vector_reproject()`](https://artessen.github.io/rgeoproc/reference/vector_reproject.md)
  : Reproject a vector layer
- [`vector_ring()`](https://artessen.github.io/rgeoproc/reference/vector_ring.md)
  : Create rings (outer buffers) around polygons
- [`vector_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/vector_zonal_stats.md)
  : Zonal statistics of a raster over polygons

## NetCDF

- [`griddata_to_nc()`](https://artessen.github.io/rgeoproc/reference/griddata_to_nc.md)
  : Write a climate4R grid object to NetCDF
- [`nc_aggregate_time()`](https://artessen.github.io/rgeoproc/reference/nc_aggregate_time.md)
  : Aggregate NetCDF files over time to rasters
- [`nc_clip()`](https://artessen.github.io/rgeoproc/reference/nc_clip.md)
  : Clip a NetCDF variable to polygons
- [`nc_stations_to_grid()`](https://artessen.github.io/rgeoproc/reference/nc_stations_to_grid.md)
  : Grid a station-based NetCDF time series
- [`nc_time()`](https://artessen.github.io/rgeoproc/reference/nc_time.md)
  : Decode the CF time axis of a NetCDF file
- [`nc_zonal_stats()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats.md)
  : Zonal statistics of a NetCDF time series over polygons
- [`nc_zonal_stats_cdo()`](https://artessen.github.io/rgeoproc/reference/nc_zonal_stats_cdo.md)
  : Zonal statistics of a NetCDF time series over one region, with CDO

## Interpolation

- [`interp_points_to_raster()`](https://artessen.github.io/rgeoproc/reference/interp_points_to_raster.md)
  : Interpolate scattered points to a raster
- [`interp_raster_to_points()`](https://artessen.github.io/rgeoproc/reference/interp_raster_to_points.md)
  : Interpolate a raster to scattered points

## Extremes and risk

- [`nc_block_maxima()`](https://artessen.github.io/rgeoproc/reference/nc_block_maxima.md)
  : Block maxima (or minima, sums, means) of NetCDF time series
- [`raster_return_levels()`](https://artessen.github.io/rgeoproc/reference/raster_return_levels.md)
  : Return levels from block maxima, fitted per cell (GEV)
- [`hazard_damage_wind()`](https://artessen.github.io/rgeoproc/reference/hazard_damage_wind.md)
  : Tropical cyclone wind damage (Emanuel sigmoid impact function)
- [`risk_ead()`](https://artessen.github.io/rgeoproc/reference/risk_ead.md)
  : Expected annual damage from return-period damage layers

## Hazard helpers

- [`hazard_depth_velocity()`](https://artessen.github.io/rgeoproc/reference/hazard_depth_velocity.md)
  : Classify flood hazard from depth and velocity (H1 to H6)
- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
  : Simulate pluvial (surface water) flooding with GRASS r.sim.water
- [`soil_green_ampt()`](https://artessen.github.io/rgeoproc/reference/soil_green_ampt.md)
  : Green-Ampt infiltration parameters from soil texture

## GRASS GIS wrappers

- [`hazard_pluvial_flood()`](https://artessen.github.io/rgeoproc/reference/hazard_pluvial_flood.md)
  : Simulate pluvial (surface water) flooding with GRASS r.sim.water
- [`raster_depressions()`](https://artessen.github.io/rgeoproc/reference/raster_depressions.md)
  : Depth of closed depressions in a DEM (GRASS GIS)
- [`raster_from_contours()`](https://artessen.github.io/rgeoproc/reference/raster_from_contours.md)
  : Interpolate a DEM from contour lines (GRASS GIS)
- [`raster_watershed()`](https://artessen.github.io/rgeoproc/reference/raster_watershed.md)
  : Delineate catchments and streams from a DEM (GRASS GIS)
