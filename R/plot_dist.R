# The value histogram (the "dist" panel): the positive grid cells of the month binned on the linear
# cells/L axis of the map, 0 to the top of the color bar in steps of style$dist$bin (100k), each bar in
# the map color of its bin's midpoint, the cells above the top in one more bar at the right. The y axis
# is this month's own by default (the class histogram carries the record scale).
#' @param v       the cell-order values of the month (NA off the domain).
#' @param palette the product palette (colors, breaks): the top of the axis is its last finite break.
#' @param ymax    the top of the y axis (NULL: this month's tallest bar).
#' @return invisibly the counts per bin, the above-top count last.
draw_dist <- function(v, palette, style, ymax = NULL, main = "Grid cells by value", cex_main = style$text$cex_main,
                      cex_axis = style$text$cex_axis, cex_small = style$text$cex_small) {
  bin <- if (is.null(style$dist$bin)) 1e5 else style$dist$bin
  top <- palette$breaks[length(palette$breaks) - 1]
  edges <- seq(0, top, by = bin)
  n <- length(edges) - 1
  v <- v[!is.na(v) & v > 0]
  k <- findInterval(v, edges, left.open = TRUE)   # 1..n for (0, top], n + 1 above the top
  counts <- tabulate(k, nbins = n + 1)
  mids <- edges[-1] - bin / 2
  cols <- c(palette$colors[findInterval(mids, palette$breaks)], palette$colors[length(palette$colors)])
  ytop <- if (is.null(ymax) || ymax <= 0) max(counts, 1) else ymax
  plot(NA, xlim = c(0, top + 2.5 * bin), ylim = c(0, ytop * 1.14), xlab = "", ylab = "grid cells", axes = FALSE, xaxs = "i", yaxs = "i", cex.lab = cex_axis)
  title(main, cex.main = cex_main)
  rect(edges[-(n + 1)], 0, edges[-1], counts[seq_len(n)], col = cols[seq_len(n)], border = "gray30", lwd = 0.4)
  rect(top + bin, 0, top + 2 * bin, counts[n + 1], col = cols[n + 1], border = "gray30", lwd = 0.4)
  text(top + 1.5 * bin, counts[n + 1], sprintf("> %s", fmt_big(top)), pos = 3, cex = cex_small, xpd = NA)
  at <- pretty(c(0, top))
  axis(1, at = at, labels = fmt_big(at), cex.axis = cex_axis)
  ay <- pretty(c(0, ytop)); ay <- ay[ay == round(ay)]   # whole grid cells, even when the tallest bar is 0 or 1
  axis(2, at = ay, las = 1, cex.axis = cex_axis)
  mtext(sprintf("%s, %s bins", style$units, fmt_big(bin)), side = 1, line = 2.4, cex = cex_axis)
  if (!isFALSE(style$frame)) box()
  invisible(counts)
}
