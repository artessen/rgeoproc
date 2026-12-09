# Recompute V-catchment outflow from saved runs using the southward flux
# component: discharge maps hold |Q|, and plane flow is diagonal.
source("validation/tier1_common.R")
rain <- 10.8 / 1000 / 3600; area <- 1620 * 1000
out <- NULL
for (d in sort(list.files(work_dir, "^vcatch_[0-9]+m_s[0-9]+$", full.names = TRUE))) {
  res <- as.integer(sub(".*vcatch_([0-9]+)m_s.*", "\\1", d)); seed <- as.integer(sub(".*_s", "", d))
  f <- file.path(d, "run_discharge_max.tif"); if (!file.exists(f)) next
  q <- terra::rast(f)
  dem <- terra::rast(file.path(work_dir, sprintf("vcatch_%dm.tif", res)))
  xc <- terra::xFromCol(q, seq_len(terra::ncol(q))); dist <- pmax(abs(xc - 810) - 10, 0)
  # Southward share of |q| from the local gradient direction (aspect, as the
  # flow direction SIMWE uses). Edge cells use the nearest valid aspect.
  asp <- terra::terrain(dem, "aspect", unit = "radians", neighbors = 8)
  asp <- terra::focal(asp, 3, "modal", na.policy = "only", na.rm = TRUE)
  nr <- terra::nrow(q); qm <- terra::as.matrix(q, wide = TRUE)
  fy <- abs(cos(terra::as.matrix(asp, wide = TRUE)[nr - 1, ]))
  chan <- dist == 0
  south <- sum(qm[nr, ] * fy, na.rm = TRUE)
  out <- rbind(out, data.frame(res_m = res, seed = seed,
                               channel_outlet_m3s = round(sum(qm[nr, chan], na.rm = TRUE), 3),
                               channel_south_flux_m3s = round(sum((qm[nr, ] * fy)[chan], na.rm = TRUE), 3),
                               plane_south_edge_m3s = round(sum((qm[nr, ] * fy)[!chan], na.rm = TRUE), 3),
                               total_south_m3s = round(south, 3), expected_m3s = round(rain * area, 3),
                               continuity = round(south / (rain * area), 3)))
}
utils::write.csv(out, file.path(res_dir, "tier1_vcatchment_flux.csv"), row.names = FALSE)
print(out)
