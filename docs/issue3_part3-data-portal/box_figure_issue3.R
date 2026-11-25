# The data of a bounding box, drawn from a download itself (issue #3, checkpoint D): the script makes
# the download of the test box (Tampa Bay to Charlotte Harbor: longitude -83.5 to -82, latitude 26.5
# to 28) for 2018 with every item, unzips it, reads its files back and draws them over the box as it
# was given: the cells of the grid table and the samples at their own positions, and the map of
# September 2018 from the ESRI ASCII grid and from the NetCDF file, each placed by what the file says
# of itself. A cell, a sample or a grid value outside the box would show here. It prints what the
# files hold: figures/box_83.5W-82W_26.5N-28N.png.
# Run from the repository root: Rscript docs/issue3_part3-data-portal/box_figure_issue3.R
for (f in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(f)
env <- new.env(); sys.source("config/products.R", envir = env)
p <- make_product(env$products$redtide, read_bundle("data/redtide_5min", verify = FALSE), root = ".")
box <- c(west = -83.5, east = -82, south = 26.5, north = 28)
month <- "201809"
d <- file.path(tempdir(), "box_figure"); unlink(d, recursive = TRUE); dir.create(d)
s <- export_spec_data(p, "201801", "201812", region = region_box(box[["west"]], box[["east"]], box[["south"]], box[["north"]]), items = c("monthly", "values", "samples", "ascii", "netcdf"))
t0 <- Sys.time(); z <- export_run_data(p, s, file.path(d, s$name), root = "."); secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
cat(sprintf("%s: %s bytes, %s files, %.1f s\n", basename(z), fmt_n(file.size(z)), nrow(zip::zip_list(z)), secs))
cat(s$label, "\n"); for (x in s$notes) cat(" ", x, "\n")
zip::unzip(z, exdir = d)
inbox <- function(lon, lat) lon >= box[["west"]] & lon <= box[["east"]] & lat >= box[["south"]] & lat <= box[["north"]]
span <- function(x) paste(fmt_num(range(x)), collapse = " to ")

# The tables, read back from the download.
G <- read_table_csv(file.path(d, s$files$grid)); V <- read_table_csv(file.path(d, s$files$values))
S <- read_table_csv(file.path(d, s$files$samples)); M <- read_table_csv(file.path(d, s$files$monthly))
cat(sprintf("%s: %s cells; centers at longitude %s, latitude %s; every center in the box: %s\n", s$files$grid, nrow(G), span(G$lon), span(G$lat), all(inbox(G$lon, G$lat))))
cat(sprintf("%s: %s rows, %s cells in each of %s months; every row in the box: %s; its cells are the grid table's: %s; values above zero: %s\n", s$files$values, fmt_n(nrow(V)),
            length(unique(V$cell)), length(unique(V$year_month)), all(inbox(V$lon, V$lat)), setequal(V$cell, G$cell), fmt_n(sum(V$value > 0))))
cat(sprintf("%s: %s rows; longitude %s, latitude %s; every sample in the box by its own position: %s; by the type of its cell: %s\n", s$files$samples, fmt_n(nrow(S)), span(S$lon), span(S$lat),
            all(inbox(S$lon, S$lat)), paste(sprintf("%s %s", names(table(S$cell_type)), fmt_n(as.vector(table(S$cell_type)))), collapse = ", ")))
cat(sprintf("  samples on a cell of the grid table: %s; on a cell that is not in it (coastal stations, on cells the grid treats as land): %s; samples whose cell has its center outside the box: %s\n",
            fmt_n(sum(S$cell %in% G$cell)), fmt_n(sum(!S$cell %in% G$cell)), fmt_n(sum(!inbox(p$cells$lon[S$cell], p$cells$lat[S$cell])))))
m <- M[M$year_month == "2018-09", ]
cat(sprintf("%s: %s rows; September 2018: n_cells %s, exposure %s, n_pos %s, max_cells %s at cell %s, n_samples %s (%s on water cells, %s above zero)\n", s$files$monthly, nrow(M), m$n_cells, fmt_num(m$exposure),
            m$n_pos, fmt_num(m$max_cells), m$max_cell, m$n_samples, m$n_samples_water, m$n_samples_pos))
cat(sprintf("  the cell values of September 2018 sum to the table's exposure: %s; the samples of September 2018 in the samples table: %s\n",
            isTRUE(all.equal(sum(V$value[V$year_month == "2018-09"]), m$exposure, tolerance = 1e-12)), sum(S$year_month == "2018-09")))

# The ESRI ASCII grid of September 2018, as its own header places it.
asc <- file.path(d, s$grids$ascii[match(month, s$months)])
cat("ESRI ASCII:", s$grids$ascii[match(month, s$months)], "\n"); cat(paste0("  ", readLines(asc, n = 6)), sep = "\n")
a <- read_ascii_grid(asc)
a_lon <- a$xllcorner + (seq_len(a$ncols) - 0.5) * a$cellsize; a_lat <- a$yllcorner + (seq_len(a$nrows) - 0.5) * a$cellsize   # west to east, south to north
a_z <- matrix(a$values, nrow = a$ncols, ncol = a$nrows)[, a$nrows:1]                                                         # the rows of the file run north to south
a_edges <- c(a$xllcorner, a$xllcorner + a$ncols * a$cellsize, a$yllcorner, a$yllcorner + a$nrows * a$cellsize)
cat(sprintf("  its edges: longitude %s to %s, latitude %s to %s; cells with a value: %s of %s; above zero: %s; sum: %s\n", fmt_num(a_edges[1]), fmt_num(a_edges[2]), fmt_num(a_edges[3]), fmt_num(a_edges[4]),
            sum(!is.na(a$values)), length(a$values), sum(a$values > 0, na.rm = TRUE), fmt_num(sum(a$values, na.rm = TRUE))))

# The NetCDF file of 2018.
ncf <- file.path(d, s$grids$netcdf); g <- read_netcdf_grid(ncf)
i <- match(as.integer(month), g$yrmo); n_z <- g$values[, , i]
cat("NetCDF:", s$grids$netcdf, sprintf("(%s KB)", format(round(file.size(ncf) / 1024), big.mark = ",")), "\n")
cat(sprintf("  lon %s from %s to %s; lat %s from %s to %s; time %s from %s to %s\n", length(g$lon), fmt_num(g$lon[1]), fmt_num(g$lon[length(g$lon)]), length(g$lat), fmt_num(g$lat[1]), fmt_num(g$lat[length(g$lat)]),
            length(g$time), format(g$time[1]), format(g$time[length(g$time)])))
cat(strwrap(sprintf("region: %s", g$attributes$region), width = 110, indent = 2, exdent = 6), sep = "\n")
cat(sprintf("  September 2018: cells with a value: %s; above zero: %s; sum: %s\n", sum(!is.na(n_z)), sum(n_z > 0, na.rm = TRUE), fmt_num(sum(n_z, na.rm = TRUE))))

# Against the product, against the tables and against each other.
grid_cell <- function(lon, lat) cell_at(lon, lat, p$grid)   # the grid cell a point falls in
ac <- as.vector(outer(seq_along(a_lon), seq_along(a_lat), function(x, y) grid_cell(a_lon[x], a_lat[y]))); av <- as.vector(a_z); nv <- as.vector(n_z)
cat("The ASCII grid's cells with a value are the grid table's:", setequal(ac[!is.na(av)], G$cell), "; its values are the product's:", identical(av[!is.na(av)], unname(p$values[ac[!is.na(av)], month])),
    "; the two grids hold the same numbers on the same cells:", identical(is.na(av), is.na(nv)) && identical(av[!is.na(av)], nv[!is.na(nv)]), "\n")
cat("The centers of the two files agree within", format(max(abs(a_lon - g$lon), abs(a_lat - g$lat)), digits = 2), "degrees ; every center of a cell with a value lies in the box:",
    all(inbox(a_lon[row(a_z)[!is.na(a_z)]], a_lat[col(a_z)[!is.na(a_z)]])), "\n")

# The figure: the box as given over the grid around it, and what the download's files place in it.
out <- "docs/issue3_part3-data-portal/figures/box_83.5W-82W_26.5N-28N.png"
if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png(out, width = 1900, height = 760, res = 120) else grDevices::png(out, width = 1900, height = 760, res = 120)
cols <- grDevices::colorRampPalette(c("#FFF7BC", "#FEC44F", "#EC7014", "#CC4C02", "#8C2D04", "#4A1486"))(60); lim <- c(2, 8)
C <- p$cells; half <- (as.numeric(p$grid$extent)[2] - as.numeric(p$grid$extent)[1]) / p$grid$ncols / 2
xl <- c(box[["west"]] - 0.5, box[["east"]] + 0.5); yl <- c(box[["south"]] - 0.5, box[["north"]] + 0.5)
squares <- function(lon, lat, col, border = NA, h = half) graphics::rect(lon - h, lat - h, lon + h, lat + h, col = col, border = border, lwd = 0.4)
backdrop <- function(title) {   # the product's grid around the box, for orientation only: land and water
  graphics::plot(NA, xlim = xl, ylim = yl, asp = 1 / cos(27.25 * pi / 180), xlab = "longitude", ylab = "latitude", main = title, cex.main = 0.92, xaxs = "i", yaxs = "i")
  k <- which(C$lon > xl[1] - 1 & C$lon < xl[2] + 1 & C$lat > yl[1] - 1 & C$lat < yl[2] + 1)
  squares(C$lon[k], C$lat[k], ifelse(C$water[k], "#E9F1F7", "#EFE3C8"))
}
given <- function() { graphics::rect(box[["west"]], box[["south"]], box[["east"]], box[["north"]], lty = 2, lwd = 2); graphics::box() }
field <- function(lon, lat, z, title) {   # a grid of the download: missing gray, zero white, above zero on the scale
  backdrop(title)
  x <- lon[row(z)]; y <- lat[col(z)]; v <- as.vector(z)
  squares(x[is.na(v)], y[is.na(v)], "gray78")
  squares(x[!is.na(v) & v == 0], y[!is.na(v) & v == 0], "white", border = "gray88")
  pos <- !is.na(v) & v > 0
  squares(x[pos], y[pos], cols[pmin(60, pmax(1, 1 + floor((pmin(pmax(log10(v[pos]), lim[1]), lim[2]) - lim[1]) / (lim[2] - lim[1]) * 59)))])
  given()
}
graphics::layout(matrix(1:4, 1), widths = c(1, 1, 1, 0.2)); graphics::par(mar = c(4, 4, 3.2, 1))
backdrop(sprintf("the grid cells (%s) and the samples of 2018 (%s)", nrow(G), fmt_n(nrow(S))))
squares(G$lon, G$lat, "#9ECAE1", border = "white")
water <- S$cell_type == "water"
graphics::points(S$lon[water], S$lat[water], pch = 16, cex = 0.35, col = grDevices::adjustcolor("#08306B", 0.55))
graphics::points(S$lon[!water], S$lat[!water], pch = 16, cex = 0.35, col = grDevices::adjustcolor("#D94801", 0.55))
given()
graphics::legend("bottomleft", inset = 0.015, cex = 0.8, bg = "white", legend = c("a grid cell of the download", sprintf("a sample on a water cell (%s)", fmt_n(sum(water))), sprintf("a coastal sample (%s)", fmt_n(sum(!water))), "the box as given"),
                 pch = c(15, 16, 16, NA), col = c("#9ECAE1", "#08306B", "#D94801", "black"), lty = c(NA, NA, NA, 2), lwd = c(NA, NA, NA, 2), pt.cex = c(1.6, 0.8, 0.8, NA))
field(a_lon, a_lat, a_z, sprintf("ESRI ASCII, September 2018 (%s by %s cells)", a$ncols, a$nrows))
field(g$lon, g$lat, n_z, sprintf("NetCDF, %s (%s by %s cells)", format(g$time[i]), length(g$lon), length(g$lat)))
graphics::par(mar = c(4, 1, 3.2, 4))
graphics::image(1, seq(lim[1], lim[2], length.out = 60), matrix(seq(lim[1], lim[2], length.out = 60), 1), col = cols, axes = FALSE, xlab = "", ylab = "", main = "cells/L", cex.main = 0.92)
graphics::axis(4, at = 2:8, labels = c("100", "1k", "10k", "100k", "1M", "10M", "100M"), las = 1); graphics::box()
invisible(grDevices::dev.off())
cat("Written:", out, "\n")
unlink(d, recursive = TRUE)
