# 01_boundary_sendai.R
# 仙台市の行政界を GADM から取得し保存（WGS84 と UTM54N）

pkgs <- c("sf","geodata","dplyr")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(sf); library(geodata); library(dplyr)
sf::sf_use_s2(FALSE)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
if (!dir.exists(base)) dir.create(base)
dir.create(file.path(base,"data","raw"), showWarnings = FALSE, recursive = TRUE)
dir.create(file.path(base,"data","processed"), showWarnings = FALSE, recursive = TRUE)

# GADM level 2（日本の市区町村レベル相当）
gadm2 <- geodata::gadm(country = "Japan", level = 2, path = file.path(base,"data","raw"))
bound2 <- st_as_sf(gadm2)

# 'Sendai' / 'Sendai-shi' / '仙台市' にマッチ
sendai <- bound2 |>
  filter(grepl("sendai", NAME_2, ignore.case = TRUE) | grepl("仙台", NAME_2)) |>
  summarise(geometry = st_union(geometry), .groups = "drop") |>
  st_set_crs(4326)

stopifnot(nrow(sendai) == 1)

# WGS84（GeoJSON）
out_wgs <- file.path(base,"data","raw","boundary_sendai_wgs84.geojson")
st_write(sendai, out_wgs, delete_dsn = TRUE)

# UTM 54N へ変換し、50m で簡略化（後続のマスク高速化）
utm54 <- "+proj=utm +zone=54 +datum=WGS84 +units=m +no_defs"
sendai_utm <- st_transform(sendai, crs = utm54) |>
  st_make_valid() |>
  st_simplify(dTolerance = 50)

# GPKG で保存
out_utm <- file.path(base,"data","processed","boundary_sendai_utm54.gpkg")
st_write(sendai_utm, out_utm, layer = "boundary", delete_dsn = TRUE)

message("Saved:")
message(out_wgs)
message(out_utm)
