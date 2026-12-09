# Download raster layers from OGC Web Map Services through GDAL.

# GDAL WMS service description (XML) for one layer and window.
.wms_xml <- function(url,
                     layer,
                     bbox,
                     size,
                     crs,
                     version,
                     format,
                     style,
                     bands,
                     datatype,
                     block_size,
                     extra,
                     bbox_order = "xyXY") {
  base <- sub("\\?.*$", "", url)
  q <- if (length(extra)) paste0(names(extra), "=", unlist(extra), collapse = "&") else ""
  esc <- function(x) gsub("&", "&amp;", x, fixed = TRUE)
  srs_tag <- if (utils::compareVersion(version, "1.3.0") >= 0) "CRS" else "SRS"
  paste0(
    "<GDAL_WMS>",
    "<Service name=\"WMS\">",
    "<Version>", version, "</Version>",
    "<ServerUrl>", esc(paste0(base, "?", q)), "</ServerUrl>",
    "<", srs_tag, ">", crs, "</", srs_tag, ">",
    "<ImageFormat>", format, "</ImageFormat>",
    "<Layers>", esc(layer), "</Layers>",
    "<Styles>", esc(style), "</Styles>",
    "<BBoxOrder>", bbox_order, "</BBoxOrder>",
    "</Service>",
    "<DataWindow>",
    "<UpperLeftX>", .num(bbox[1]), "</UpperLeftX><UpperLeftY>", .num(bbox[4]), "</UpperLeftY>",
    "<LowerRightX>", .num(bbox[3]), "</LowerRightX><LowerRightY>", .num(bbox[2]), "</LowerRightY>",
    "<SizeX>", size[1], "</SizeX><SizeY>", size[2], "</SizeY>",
    "</DataWindow>",
    "<BandsCount>", bands, "</BandsCount>",
    "<DataType>", datatype, "</DataType>",
    "<BlockSizeX>", block_size, "</BlockSizeX><BlockSizeY>", block_size, "</BlockSizeY>",
    "<MaxConnections>4</MaxConnections>",
    "<ZeroBlockHttpCodes>204,404</ZeroBlockHttpCodes>",
    "</GDAL_WMS>")
}

#' Download a WMS layer as a GeoTIFF
#'
#' Requests one layer of an OGC Web Map Service over a bounding box and
#' writes it as a GeoTIFF. GDAL fetches the image in tiles of `block_size`
#' pixels, so large areas at fine resolution work without one huge GetMap
#' request. Use a service format that carries data values (e.g.
#' `"image/geotiff"`) rather than a rendered picture (`"image/png"`) when the
#' values matter.
#'
#' The terms of use of each service apply, including any limit on bulk
#' downloads.
#'
#' @param url Service endpoint, e.g. `"https://example.org/geoserver/wms"`.
#'   Any query string is dropped; use `extra` for vendor parameters.
#' @param layer Layer name (the `LAYERS` parameter).
#' @param bbox Bounding box `c(xmin, ymin, xmax, ymax)` in `crs` units.
#' @param output Output GeoTIFF path.
#' @param res Cell size in `crs` units (one or two values). Alternatively give
#'   `size`.
#' @param size Image size in pixels, `c(ncol, nrow)`.
#' @param crs CRS of the request (default `"EPSG:4326"`).
#' @param version WMS version (default `"1.3.0"`).
#' @param bbox_order Axis order of the `BBOX` request parameter, as GDAL's
#'   `BBoxOrder`: `"xyXY"` (x/longitude first) or `"yxYX"` (y/latitude
#'   first). By default `"yxYX"` for a geographic `crs` with WMS 1.3.0, which
#'   follows the EPSG latitude-longitude axis order, and `"xyXY"` otherwise.
#'   Set it explicitly for projected CRSs whose EPSG definition puts northing
#'   first.
#' @param format Image format requested from the server.
#' @param style Style name (`STYLES` parameter); empty for the default.
#' @param time Optional `TIME` value, e.g. `"2020-01-01"`.
#' @param extra Named list of further vendor parameters appended to every
#'   request, e.g. `list(SEASON = "S1")`.
#' @param bands Number of bands returned by the server.
#' @param datatype GDAL data type of the returned image, e.g. `"Float32"`,
#'   `"Byte"`.
#' @param block_size Tile size, in pixels, of each request.
#' @inheritParams raster_compress
#' @return The output path, invisibly.
#' @examples
#' \dontrun{
#' # Needs network access to a WMS server
#' raster_from_wms("https://ows.terrestris.de/osm/service", "OSM-WMS",
#'                 c(12.3, 45.4, 12.4, 45.5), tempfile(fileext = ".tif"),
#'                 res = 0.0005, format = "image/png", bands = 3, datatype = "Byte")
#' }
#' @family raster
#' @export
raster_from_wms <- function(url,
                            layer,
                            bbox,
                            output,
                            res = NULL,
                            size = NULL,
                            crs = "EPSG:4326",
                            version = "1.3.0",
                            format = "image/geotiff",
                            style = "",
                            time = NULL,
                            extra = list(),
                            bands = 1,
                            datatype = "Float32",
                            block_size = 1024,
                            bbox_order = NULL,
                            gdal_options = gdal_co(),
                            overwrite = FALSE,
                            verbose = FALSE) {
  stopifnot(length(bbox) == 4, bbox[3] > bbox[1], bbox[4] > bbox[2])
  if (is.null(size)) {
    if (is.null(res)) stop("Provide either 'res' or 'size'.", call. = FALSE)
    res <- rep_len(res, 2)
    size <- c(round((bbox[3] - bbox[1]) / res[1]), round((bbox[4] - bbox[2]) / res[2]))
  }
  .check_output(output, overwrite)
  if (!is.null(time)) extra$TIME <- time
  if (is.null(bbox_order)) {
    geo <- isTRUE(sf::st_crs(crs)$IsGeographic)
    bbox_order <- if (geo && utils::compareVersion(version, "1.3.0") >= 0) "yxYX" else "xyXY"
  }
  bbox_order <- match.arg(bbox_order, c("xyXY", "yxYX"))
  xml <- tempfile(fileext = ".xml")
  on.exit(unlink(xml), add = TRUE)
  writeLines(.wms_xml(url, layer, bbox, size, crs, version, format, style, bands, datatype,
                      block_size, extra, bbox_order), xml)
  # Writing...
  .gdal("translate", xml, output, c("-of", "GTiff", .co_args(gdal_options)), verbose)
}
