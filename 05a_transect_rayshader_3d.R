# 05a_transect_rayshader_3d.R
# （任意）コリドー DEM を zscale = 30 で 3D スナップショット。

pkgs <- c("raster","rayshader","rgl")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(raster); library(rayshader); library(rgl)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
in_dem <- file.path(base,"data","processed","dem_sendai_utm54_transect_1km.tif")
stopifnot(file.exists(in_dem))

dir.create(file.path(base,"outputs"), showWarnings = FALSE, recursive = TRUE)

dem_tr <- raster(in_dem)
elmat <- raster_to_matrix(dem_tr)

zscale <- 30  # 指定どおり
amb <- ambient_shade(elmat, zscale = zscale)
ray <- ray_shade(elmat, zscale = zscale, lambert = TRUE)

elmat %>%
  sphere_shade(
    texture = create_texture("#6D597A","#355070","#B56576","#E56B6F","#EAAC8B"),
    sunangle = 45
  ) %>%
  add_shadow(ray, max_darken = 0.45) %>%
  add_shadow(amb, max_darken = 0.25) %>%
  plot_3d(elmat, zscale = zscale, windowsize = c(1200, 800), zoom = 0.7)

out_png <- file.path(base,"outputs","sendai_transect_terrain_zscale30.png")
rgl::rgl.snapshot(out_png)
rgl::rgl.close()
message("Saved: ", out_png)
