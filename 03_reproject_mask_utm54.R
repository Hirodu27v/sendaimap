# 03_reproject_mask_utm54.R
# UTM54N へ再投影し、仙台市境界でマスク

pkgs <- c("sf","raster")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(sf); library(raster)
sf::sf_use_s2(FALSE)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
in_dem <- file.path(base,"data","raw","dem_sendai_wgs84.tif")
in_bnd <- file.path(base,"data","processed","boundary_sendai_utm54.gpkg")
stopifnot(file.exists(in_dem), file.exists(in_bnd))

dem_wgs84 <- raster(in_dem)
sendai_utm <- st_read(in_bnd, layer = "boundary", quiet = TRUE)

utm54 <- "+proj=utm +zone=54 +datum=WGS84 +units=m +no_defs"
dem_utm <- projectRaster(dem_wgs84, crs = utm54, method = "bilinear")

# マスク（sf -> sp 変換）
dem_utm <- mask(dem_utm, as(sendai_utm, "Spatial"))

out_dem <- file.path(base,"data","processed","dem_sendai_utm54.tif")
writeRaster(dem_utm, out_dem, overwrite = TRUE)

message("Saved: ", out_dem)
print(res(dem_utm))
print(crs(dem_utm))
rng <- range(values(dem_utm), na.rm = TRUE)
message(sprintf("Elevation range: %.1f to %.1f m", rng[1], rng[2]))
