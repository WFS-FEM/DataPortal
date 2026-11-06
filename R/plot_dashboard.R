# The dashboard of one month on one device: A the map with the key-information box and the four
# neighboring months (two back, two ahead) to its right, C the class histogram, the value histogram
# and D the samples across the middle, and B the record series across the bottom. The static test
# product of step P3 and, later, the one-page export of Part 2; the app composes the same panels from
# pre-rendered images, with its controls on the left.
#' @param product the product object (make_product).
#' @param yrmo    the month to draw.
#' @param metric  the series metric (style$series$default).
#' @param ymax    the top of the class histogram axis: "record" (the largest class count over the viewer months), a number, or NULL (this month).
draw_dashboard <- function(product, yrmo, metric = product$style$series$default, ymax = "record") {
  p <- product; st <- p$style; g <- p$geometry; tx <- st$text
  if (!(yrmo %in% p$months$yrmo)) stop("No month ", yrmo, " in the product", call. = FALSE)
  vm <- p$viewer_months
  i <- match(yrmo, vm)
  row <- p$summary[p$summary$yrmo == yrmo, ]
  neighbor <- function(k) if (!is.na(i) && i + k >= 1 && i + k <= length(vm)) vm[i + k] else NA
  if (identical(ymax, "record")) ymax <- bands_ymax(p)
  op <- par(no.readonly = TRUE); on.exit(par(op))
  par(oma = c(0, 0, 1.6, 0))
  # columns at 4, 7, 8, 9.5, 12 inches: the map 7 wide; the info and the thumbnails (2.5 each) 5 wide; the middle row three 4-inch panels
  layout(matrix(c(1, 1, 3, 3, 3,
                  1, 1, 7, 7, 8,
                  1, 1, 9, 9, 10,
                  4, 5, 5, 6, 6,
                  2, 2, 2, 2, 2), nrow = 5, byrow = TRUE),
         widths = c(4, 3, 1, 1.5, 2.5), heights = c(2.2, 2.2, 2.2, 4.2, 2.7))
  par(cex = 1)   # layout() shrinks the base text size to 0.66 for three or more rows; the panels must read as the cached PNGs do
  # A: the map
  par(mar = c(0.6, 0.6, 2.2, 5.0))
  draw_map(p$values[, yrmo], g, p$palette, st, main = month_name(yrmo), info = map_info_lines(row, st),
           info_pos = st$map$info$position, info_inset = st$map$info$inset, cbar = TRUE)
  # B: the series
  par(mar = c(2.8, 4.4, 2.2, 1.2))
  draw_series(p$summary, p$months, st, metric = metric, viewer_months = vm, at = yrmo)
  mtext(sprintf("the red line marks %s", month_short(yrmo)), side = 3, line = 0.3, cex = tx$cex_small, adj = 1)
  # the key-information box, untitled, its top edge level with the map's
  par(mar = c(0.4, 0.8, 2.2, 0.4))
  draw_info(p$info(row, p), st)
  # C: the class histogram (the record scale) and the value histogram (this month's scale)
  par(mar = c(3.4, 4.6, 2.4, 0.8))
  draw_bands(row, st, ymax = ymax)
  par(mar = c(3.6, 4.6, 2.4, 0.8))
  draw_dist(p$values[, yrmo], p$palette, st)
  # D: the samples
  par(mar = c(0.6, 0.6, 2.0, 0.6))
  pts <- if (is.null(p$samples)) NULL else p$samples[p$samples$yrmo == yrmo, ]
  draw_samples(pts, g, st, main = sprintf("FWC samples, %s", month_name(yrmo)), row = row)
  # E: the neighbors, two months back to two months ahead, titled by their slot ("none" beyond the ends of the record)
  par(mar = c(0.4, 0.4, 1.8, 0.4))
  for (k in c(-2, -1, 1, 2)) {
    m <- neighbor(k)
    slot <- sprintf("%d mo. %s", abs(k), if (k < 0) "prior" else "forward")
    draw_map(if (is.na(m)) NULL else p$values[, m], g, p$palette, st, main = slot, placeholder = if (is.na(m)) "none" else NULL,
             cbar = FALSE, cex_main = 0.85 * tx$cex_main)
  }
  mtext(p$name, side = 3, outer = TRUE, line = 0.2, adj = 0, cex = tx$cex_main, font = 2)
  invisible(row)
}

#' A text panel: the lines from the top, wrapped to the panel width (continuations indented), the text
#' shrunk in steps when the lines do not fit the height.
draw_info <- function(lines, style, main = "", cex = style$text$cex_info, cex_main = style$text$cex_main) {
  plot.new(); plot.window(xlim = c(0, 1), ylim = c(0, 1))
  title(main, cex.main = cex_main)
  wrap <- function(cex) {
    out <- character(0)
    for (l in lines) {
      w <- strwidth(l, cex = cex)
      if (w <= 0.96) { out <- c(out, l); next }
      parts <- strwrap(l, width = max(10, floor(nchar(l) * 0.94 / w)))
      out <- c(out, parts[1], paste0("    ", parts[-1]))
    }
    out
  }
  repeat {
    txt <- wrap(cex)
    h <- 1.4 * strheight("M", cex = cex)
    if (length(txt) * h <= 0.98 || cex <= 0.5) break
    cex <- cex - 0.05
  }
  text(0.01, 0.985 - h * (seq_along(txt) - 1), txt, adj = c(0, 1), cex = cex)
  box(col = "gray60")
  invisible(txt)
}
