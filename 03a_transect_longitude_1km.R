# 03a_transect_longitude_1km.R
# 仙台市中心（行政界の重心）の経度を通る「経線」に ±500 m のコリドーを作成し、
# DEM をその帯で切り出す（1 km 幅）。

pkgs <- c("sf","raster")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(sf); library(raster)
sf::sf_use_s2(FALSE)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
in_bnd <- file.path(base,"data","processed","boundary_sendai_utm54.gpkg")
in_dem <- file.path(base,"data","processed","dem_sendai_utm54.tif")
stopifnot(file.exists(in_bnd), file.exists(in_dem))

# 入力読み込み
sendai_utm <- st_read(in_bnd, layer = "boundary", quiet = TRUE)
dem_utm    <- raster(in_dem)

# ----- パラメータ -----
corridor_half_width_m <- 500   # 片側 500 m => 幅 1 km
lon_override <- NA             # 数値を入れると経度を固定（例：140.88）

# 経線の作成：WGS84上で「経度=一定」の線を作ってから UTM へ変換
sendai_wgs <- st_transform(sendai_utm, 4326)
bb <- st_bbox(sendai_wgs)

if (is.na(lon_override)) {
  lon0 <- st_coordinates(st_centroid(sendai_wgs))[1]
} else {
  lon0 <- lon_override[1]
}

line_wgs <- st_sfc(
  st_linestring(matrix(c(lon0, bb["ymin"], lon0, bb["ymax"]), ncol = 2, byrow = TRUE)),
  crs = 4326
)
line_utm <- st_transform(line_wgs, st_crs(sendai_utm))

# コリドー生成（±500m）し、仙台市領域でクリップ
corridor <- st_buffer(line_utm, dist = corridor_half_width_m)
corridor <- st_intersection(corridor, sendai_utm)

# DEM を切り出し（crop -> mask）
dem_crop <- crop(dem_utm, extent(as(corridor, "Spatial")))
dem_transect <- mask(dem_crop, as(corridor, "Spatial"))

# 保存
out_corridor <- file.path(base,"data","processed","transect_corridor_utm54.gpkg")
st_write(corridor, out_corridor, layer = "corridor", delete_dsn = TRUE)

out_dem <- file.path(base,"data","processed","dem_sendai_utm54_transect_1km.tif")
writeRaster(dem_transect, out_dem, overwrite = TRUE)

message("Saved corridor: ", out_corridor)
message("Saved transect DEM: ", out_dem)
print(res(dem_transect))
print(extent(dem_transect))
cells <- ncell(dem_transect)
message(sprintf("Cells in transect DEM: %s (was %s)", format(cells, big.mark=","), format(ncell(dem_utm), big.mark=",")))
