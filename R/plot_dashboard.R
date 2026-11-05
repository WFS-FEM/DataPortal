# The dashboard of one month on one device: A the map, B the record series, C the class histogram,
# D the samples, E and F the previous and next month, and the key-information box. The static test
# product of step P3 and, later, the one-page export of Part 2; the app composes the same panels from
# pre-rendered images.
#' @param product the product object (make_product).
#' @param yrmo    the month to draw.
#' @param metric  the series metric (style$series$default).
#' @param ymax    the top of the histogram axis: "record" (the largest class count over the viewer months), a number, or NULL (this month).
draw_dashboard <- function(product, yrmo, metric = product$style$series$default, ymax = "record") {
  p <- product; st <- p$style; g <- p$geometry
  if (!(yrmo %in% p$months$yrmo)) stop("No month ", yrmo, " in the product", call. = FALSE)
  vm <- p$viewer_months
  i <- match(yrmo, vm)
  row <- p$summary[p$summary$yrmo == yrmo, ]
  lab <- function(m) paste0(substr(m, 1, 4), "-", substr(m, 5, 6))
  prev <- if (!is.na(i) && i > 1) vm[i - 1] else NA; nxt <- if (!is.na(i) && i < length(vm)) vm[i + 1] else NA
  if (identical(ymax, "record")) ymax <- max(as.matrix(p$summary[p$summary$yrmo %in% vm, st$bands$columns]), 1)
  op <- par(no.readonly = TRUE); on.exit(par(op))
  layout(matrix(c(1, 1, 3, 3,
                  1, 1, 4, 4,
                  1, 1, 5, 6,
                  1, 1, 7, 7,
                  2, 2, 2, 2), nrow = 5, byrow = TRUE),
         widths = c(1.45, 1.45, 1, 1), heights = c(1, 1, 0.9, 1.1, 1.25))
  # A: the map
  par(mar = c(0.6, 0.6, 2.2, 4.6))
  draw_map(p$values[, yrmo], g, p$palette, st, main = sprintf("%s: %s", lab(yrmo), p$name), info = map_info_lines(row, st), cbar = TRUE)
  mtext(sprintf("method: %s", if (is.null(st$labels$use[[row$use]])) row$use else st$labels$use[[row$use]]), side = 3, line = 0.15, cex = 0.55 * st$text$cex_info, adj = 0)
  # B: the series
  par(mar = c(2.6, 4.6, 1.6, 1.2))
  draw_series(p$summary, p$months, st, metric = metric, viewer_months = vm, at = yrmo, cex_axis = 0.7, cex_lab = 0.75)
  mtext(sprintf("%s to %s over the Gulf domain (the Atlantic-side box excluded); hull-served months gray, MODIS-served blue, VIIRS-served gold; the red line is %s", lab(vm[1]), lab(vm[length(vm)]), lab(yrmo)),
        side = 3, line = 0.2, cex = 0.5 * st$text$cex_info, adj = 0)
  # C: the class histogram
  par(mar = c(2.4, 3.6, 2.2, 0.8))
  draw_bands(row, st, ymax = ymax, main = "Cells by class", cex_main = 0.9 * st$text$cex_main, cex_info = st$text$cex_info)
  # D: the samples
  par(mar = c(0.6, 0.6, 2.2, 0.6))
  pts <- if (is.null(p$samples)) NULL else p$samples[p$samples$yrmo == yrmo, ]
  draw_samples(pts, g, st, main = sprintf("FWC samples %s", lab(yrmo)), info = sample_info_lines(row, st), cex_main = 0.9 * st$text$cex_main, cex_info = 0.85 * st$text$cex_info, cex_pts = 0.8 * st$text$cex_pts)
  # E, F: the neighbors
  par(mar = c(0.4, 0.4, 1.8, 0.4))
  for (nb in list(list(m = prev, what = "previous"), list(m = nxt, what = "next"))) {
    if (is.na(nb$m)) draw_map(NULL, g, p$palette, st, main = nb$what, placeholder = "none", cbar = FALSE, cex_main = 0.75 * st$text$cex_main)
    else draw_map(p$values[, nb$m], g, p$palette, st, main = sprintf("%s: %s", nb$what, lab(nb$m)), cbar = FALSE, cex_main = 0.75 * st$text$cex_main)
  }
  # The key-information box
  par(mar = c(0.4, 0.8, 1.8, 0.4))
  plot.new(); plot.window(xlim = c(0, 1), ylim = c(0, 1)); title("Key information", cex.main = 0.9 * st$text$cex_main)
  lines_info <- p$info(row, p)
  text(0.01, seq(0.97, 0.03, length.out = max(length(lines_info), 2))[seq_along(lines_info)], lines_info, adj = c(0, 1), cex = 0.95 * st$text$cex_info)
  box(col = "gray60")
  invisible(row)
}
