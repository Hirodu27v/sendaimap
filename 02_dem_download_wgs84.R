# 02_dem_download_wgs84.R
# elevatr で約30m級DEMを取得（WGS84, bboxクリップ）

pkgs <- c("sf","raster","elevatr")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(sf); library(raster); library(elevatr)
sf::sf_use_s2(FALSE)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
in_wgs <- file.path(base,"data","raw","boundary_sendai_wgs84.geojson")
stopifnot(file.exists(in_wgs))

sendai <- st_read(in_wgs, quiet = TRUE)
bb <- st_bbox(sendai)

# bbox で取得（高速化のため）。後で正確にマスクします。
dem_wgs84 <- elevatr::get_elev_raster(sendai, z = 12, clip = "bbox")

out_dem <- file.path(base,"data","raw","dem_sendai_wgs84.tif")
writeRaster(dem_wgs84, out_dem, overwrite = TRUE)

message("Saved: ", out_dem)
print(res(dem_wgs84))
print(crs(dem_wgs84))
