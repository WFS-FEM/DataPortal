# Where the samples of the red tide bundle fall on the grid (issue #3, checkpoint A, 24 Nov 2026):
# the numbers of the README's section on the coastal stations. Holden asked whether the samples in
# cells the grid treats as land are used by the model, and what to call them.
# Run from the repository root: Rscript docs/issue3_part3-data-portal/coastal_samples_issue3.R
for (f in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(f)
env <- new.env(); sys.source("config/products.R", envir = env)
p <- make_product(env$products$redtide, read_bundle("data/redtide_5min", verify = FALSE), root = ".")
S <- p$samples[p$samples$yrmo %in% p$viewer_months, ]; C <- p$cells; g <- p$grid
type <- sample_cell_type(p, S$cell)
cat("Samples of the viewer months:", fmt_n(nrow(S)), "\n")
print(table(type, positive = S$cells > 0)[c("water", "coastal", "outside"), ])
cat("Share of coastal stations:", sprintf("%.1f%%", 100 * mean(type == "coastal")), "; by year, lowest, median and highest:",
    sprintf("%.1f%%", 100 * quantile(tapply(type == "coastal", substr(S$yrmo, 1, 4), mean), c(0, 0.5, 1))), "\n")

# The cells the grid treats as land that hold samples: does a water cell touch them (eight neighbors)?
touches_water <- function(cell) {
  r <- C$row[cell] + rep(-1:1, each = 3); k <- C$col[cell] + rep(-1:1, times = 3)
  ok <- r >= 1 & r <= g$nrows & k >= 1 & k <= g$ncols
  any(C$water[(r[ok] - 1) * g$ncols + k[ok]])
}
land <- S[type == "coastal", ]; cells <- sort(unique(land$cell)); touch <- vapply(cells, touches_water, logical(1))
cat("Cells the grid treats as land that hold samples:", length(cells), "; touching a water cell:", sum(touch), "\n")
cat("Coastal stations in a cell that touches a water cell:", fmt_n(sum(land$cell %in% cells[touch])), "of", fmt_n(nrow(land)),
    sprintf("(%.1f%%)", 100 * mean(land$cell %in% cells[touch])), "\n")

# The distance from each coastal station to the center of the nearest water cell (equirectangular, km).
W <- C[C$water, c("lon", "lat")]
km <- vapply(seq_len(nrow(land)), function(i) min(sqrt(((W$lon - land$lon[i]) * 111.32 * cos(land$lat[i] * pi / 180))^2 + ((W$lat - land$lat[i]) * 110.57)^2)), 0)
cat("Distance to the nearest water cell's center, km: median", round(median(km), 1), "; 90%", round(quantile(km, 0.9), 1), "; within 10 km", sprintf("%.1f%%", 100 * mean(km <= 10)), "\n")

# The pipeline's nearshore set is a set of water cells (grid.csv$nearshore), and most samples lie on it.
cat("Cells of the nearshore set:", sum(C$nearshore, na.rm = TRUE), "; all water:", all(C$water[which(C$nearshore)]), "\n")
cat("Samples on a water cell of the nearshore set:", fmt_n(sum(type == "water" & C$nearshore[S$cell], na.rm = TRUE)),
    "; on another water cell:", fmt_n(sum(type == "water" & !C$nearshore[S$cell], na.rm = TRUE)), "\n")
