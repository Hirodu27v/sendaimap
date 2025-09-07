# 04a_transect_minimap_svg.R
# コリドー（1km幅）に限定したミニマップを作成して SVG 出力。

pkgs <- c("sf","raster","ggplot2")
to_install <- setdiff(pkgs, rownames(installed.packages()))
if (length(to_install)) install.packages(to_install, repos = "https://cloud.r-project.org")

library(sf); library(raster); library(ggplot2)

base <- normalizePath("sendai_pipeline", mustWork = FALSE)
in_dem <- file.path(base,"data","processed","dem_sendai_utm54_transect_1km.tif")
in_cor <- file.path(base,"data","processed","transect_corridor_utm54.gpkg")
stopifnot(file.exists(in_dem), file.exists(in_cor))

dem_tr <- raster(in_dem)
corridor <- st_read(in_cor, layer = "corridor", quiet = TRUE)

dir.create(file.path(base,"outputs"), showWarnings = FALSE, recursive = TRUE)

cell_m <- res(dem_tr)[1]

# 細帯なので縮約は控えめ：目安 50～100 m
agg_target_m <- 100
fact <- max(1, round(agg_target_m / cell_m))
dem_lo <- aggregate(dem_tr, fact = fact, fun = mean)

slope  <- terrain(dem_lo, opt = "slope")
aspect <- terrain(dem_lo, opt = "aspect")
hill   <- hillShade(slope, aspect, 40, 270)

# コリドー内の等高線（間隔 50m：細帯で見やすい）
rng <- range(values(dem_lo), na.rm = TRUE)
levels <- seq(floor(rng[1]/50)*50, ceiling(rng[2]/50)*50, by = 50)

contour_sf <- st_as_sf(rasterToContour(dem_lo, levels = levels))
contour_sf <- st_set_crs(contour_sf, st_crs(corridor))

hill_df <- as.data.frame(hill, xy = TRUE)
hill_df <- hill_df[!is.na(hill_df$layer), ]

p <- ggplot(hill_df) +
  geom_raster(aes(x = x, y = y, fill = layer)) +
  geom_sf(data = contour_sf, aes(color = level), linewidth = 0.2) +
  geom_sf(data = corridor, color = "gray16", fill = "transparent", linewidth = 0.5) +
  scale_color_gradient(low = "#6D597A", high = "#B56576") +
  scale_fill_gradient(low = "#696969", high = "#DCDCDC") +
  coord_sf(expand = FALSE) +
  theme_void() +
  theme(legend.position = "none")

out_svg <- file.path(base,"outputs","sendai_transect_minimap.svg")
ggsave(out_svg, p, width = 10, height = 6)
message("Saved: ", out_svg)
