# The class histogram (panel C): the grid cells of the month in each class, the counts above the bars.
#' @param row  the summary row of the month.
#' @param ymax the top of the y axis. NULL: this month's largest class, so the axis scales with the
#'   month and a small month still shows its bars (the Dashboard's panel; Holden, 28 Nov 2026). A
#'   number fixes it (the exported one-page dashboard takes the record's, bands_ymax()).
draw_bands <- function(row, style, ymax = NULL, main = sprintf("Grid cells by class, %s", style$units), cex_main = style$text$cex_main, cex_info = style$text$cex_info, cex_axis = style$text$cex_axis) {
  counts <- as.integer(row[style$bands$columns])
  top <- if (is.null(ymax) || ymax <= 0) max(counts, 1) else ymax
  bp <- barplot(counts, col = style$bands$colors, border = "gray30", ylim = c(0, top * 1.14),
                main = main, cex.main = cex_main, cex.axis = cex_axis, cex.lab = cex_axis, las = 1, ylab = "grid cells", yaxs = "i", axes = FALSE)
  # the axis counts cells: the ticks barplot() would draw, the whole numbers among them (an axis that
  # scales to a month of three cells would else read 0.5, 1.5 and 2.5 cells)
  at <- count_ticks(axTicks(2))
  axis(2, at = at, cex.axis = cex_axis, las = 1)
  # the class labels on two lines ("10k to" / "100k"), every one drawn (axis() would drop labels that touch)
  mtext(sub(" to ", " to\n", style$bands$labels, fixed = TRUE), side = 1, at = bp, line = 1.3, cex = 0.9 * cex_axis, padj = 0.5)
  text(bp, counts, labels = fmt_n(counts), pos = 3, cex = cex_info, xpd = NA)
  if (!isFALSE(style$frame)) box()
  invisible(bp)
}

#' The ticks of an axis of counts: the whole numbers among the ticks given.
count_ticks <- function(at) at[abs(at - round(at)) < 1e-8]

#' The top of the class histogram axis over the viewer months: the axis of the exported one-page
#' dashboard, the same for every month of the record.
bands_ymax <- function(product) {
  if (is.null(product$style$bands)) return(NULL)
  S <- product$summary[product$summary$yrmo %in% product$viewer_months, product$style$bands$columns, drop = FALSE]
  max(as.matrix(S), 1)
}
