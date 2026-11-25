# The grids of a download, read back and drawn (issue #3, checkpoint B): the script makes the
# download of 2018 with both grid formats, unzips it, reads the ESRI ASCII grid of September 2018 in
# base R and the NetCDF file through ncdf4, prints what the files say of themselves (the header, the
# dimensions, the time axis, the attributes, the cells with a value) and draws the two readings side
# by side from the files alone: figures/grids_201809.png. A map that comes out upside down or
# shifted would show here.
# Run from the repository root: Rscript docs/issue3_part3-data-portal/grids_figure_issue3.R
for (f in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(f)
env <- new.env(); sys.source("config/products.R", envir = env)
p <- make_product(env$products$redtide, read_bundle("data/redtide_5min", verify = FALSE), root = ".")
d <- file.path(tempdir(), "grids_figure"); unlink(d, recursive = TRUE); dir.create(d)
s <- export_spec_data(p, "201801", "201812", items = c("ascii", "netcdf"))
zip::unzip(export_run_data(p, s, file.path(d, s$name), root = "."), exdir = d)

# The ESRI ASCII grid of September 2018, as its own header places it.
asc <- file.path(d, "ascii", "redtide_values_201809.asc")
cat("ESRI ASCII:", basename(asc), "\n"); cat(paste0("  ", readLines(asc, n = 6)), sep = "\n")
a <- read_ascii_grid(asc)
a_lon <- a$xllcorner + (seq_len(a$ncols) - 0.5) * a$cellsize; a_lat <- a$yllcorner + (seq_len(a$nrows) - 0.5) * a$cellsize   # west to east, south to north
a_z <- matrix(a$values, nrow = a$ncols, ncol = a$nrows)[, a$nrows:1]                                                         # the rows of the file run north to south
cat("  cells with a value:", sum(!is.na(a$values)), "of", length(a$values), "; above zero:", sum(a$values > 0, na.rm = TRUE), "; sum:", fmt_num(sum(a$values, na.rm = TRUE)), "\n")
cat("  projection file:", readLines(sub("asc$", "prj", asc)), "\n")

# The NetCDF file of 2018.
ncf <- file.path(d, s$grids$netcdf); g <- read_netcdf_grid(ncf)
cat("NetCDF:", basename(ncf), sprintf("(%s KB)", format(round(file.size(ncf) / 1024), big.mark = ",")), "\n")
cat("  variable:", g$name, "in", g$units, ";", g$long_name, "\n")
cat("  dimensions: lon", length(g$lon), "from", fmt_num(g$lon[1]), "to", fmt_num(g$lon[length(g$lon)]), "; lat", length(g$lat), "from", fmt_num(g$lat[1]), "to", fmt_num(g$lat[length(g$lat)]),
    "; time", length(g$time), "from", format(g$time[1]), "to", format(g$time[length(g$time)]), "\n")
cat("  yrmo:", g$yrmo, "\n")
for (k in names(g$attributes)) cat(strwrap(sprintf("%s: %s", k, g$attributes[[k]]), width = 110, indent = 2, exdent = 6), sep = "\n")
i <- match(201809L, g$yrmo); n_z <- g$values[, , i]
cat("  September 2018: cells with a value:", sum(!is.na(n_z)), "; above zero:", sum(n_z > 0, na.rm = TRUE), "; sum:", fmt_num(sum(n_z, na.rm = TRUE)), "\n")

# Against the product and against each other.
cells <- as.vector(netcdf_cells(s$region)); data <- cells %in% s$region$cells
cat("The two readings hold the same numbers:", identical(as.vector(a_z)[data], as.vector(n_z)[data]), "; the product's:", identical(as.vector(n_z)[data], unname(p$values[cells[data], "201809"])),
    "; the bundle's exposure of the month:", fmt_num(p$summary$exposure[p$summary$yrmo == "201809"]), "\n")
cat("The centers of the two files agree within", format(max(abs(a_lon - g$lon), abs(a_lat - g$lat)), digits = 2), "degrees\n")

# A GIS library on the same two files (terra, through GDAL), where it is installed.
if (requireNamespace("terra", quietly = TRUE)) {
  want <- window_values(p, s$region, "201809")                       # row-major from the northwest corner, as terra's values
  r <- suppressWarnings(terra::rast(asc)); v <- terra::values(r)[, 1]
  cat("terra", as.character(utils::packageVersion("terra")), "with GDAL", terra::gdal(), "\n")
  cat("  the ASCII grid: extent", fmt_num(as.vector(terra::ext(r))), "; cell", fmt_num(terra::res(r)), ";", terra::crs(r, describe = TRUE)$name, "from the .prj ;", terra::datatype(r),
      "; the same cells with a value:", identical(which(!is.na(v)), which(!is.na(want))), "; largest relative difference to the product:", format(max(abs(v - want) / pmax(want, 1), na.rm = TRUE), digits = 2), "\n")
  n <- suppressWarnings(terra::rast(ncf, subds = g$name)); v <- terra::values(n[[i]])[, 1]
  cat("  the NetCDF file: extent", fmt_num(round(as.vector(terra::ext(n)), 10)), "; EPSG", terra::crs(n, describe = TRUE)$code, ";", terra::nlyr(n), "layers from", format(as.Date(terra::time(n))[1]), "to",
      format(as.Date(terra::time(n))[terra::nlyr(n)]), ";", terra::datatype(n)[1], "; the same cells with a value:", identical(which(!is.na(v)), which(!is.na(want))),
      "; the product's values:", identical(v[!is.na(v)], want[!is.na(want)]), "\n")
  rm(r, n); invisible(gc())
}

# The figure: the two readings with one scale (log10 of cells/L above zero; zero white; missing gray).
out <- "docs/issue3_part3-data-portal/figures/grids_201809.png"
if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png(out, width = 1500, height = 700, res = 120) else grDevices::png(out, width = 1500, height = 700, res = 120)
cols <- grDevices::colorRampPalette(c("#FFF7BC", "#FEC44F", "#EC7014", "#CC4C02", "#8C2D04", "#4A1486"))(60); lim <- c(2, 8)
panel <- function(lon, lat, z, title) {
  graphics::image(lon, lat, ifelse(is.na(z), 1, NA), col = "gray82", xlab = "longitude", ylab = "latitude", asp = 1 / cos(27.75 * pi / 180), main = title, cex.main = 0.95)
  graphics::image(lon, lat, ifelse(!is.na(z) & z == 0, 1, NA), col = "white", add = TRUE)
  graphics::image(lon, lat, ifelse(!is.na(z) & z > 0, pmin(pmax(log10(z), lim[1]), lim[2]), NA), col = cols, zlim = lim, add = TRUE)
  graphics::box()
}
graphics::layout(matrix(1:3, 1), widths = c(1, 1, 0.22)); graphics::par(mar = c(4, 4, 3, 1))
panel(a_lon, a_lat, a_z, "ESRI ASCII: ascii/redtide_values_201809.asc")
panel(g$lon, g$lat, n_z, sprintf("NetCDF: %s, %s", basename(ncf), format(g$time[i])))
graphics::par(mar = c(4, 1, 3, 4))
graphics::image(1, seq(lim[1], lim[2], length.out = 60), matrix(seq(lim[1], lim[2], length.out = 60), 1), col = cols, axes = FALSE, xlab = "", ylab = "", main = "cells/L", cex.main = 0.95)
graphics::axis(4, at = 2:8, labels = c("100", "1k", "10k", "100k", "1M", "10M", "100M"), las = 1); graphics::box()
invisible(grDevices::dev.off())
cat("Written:", out, "\n")
unlink(d, recursive = TRUE)
