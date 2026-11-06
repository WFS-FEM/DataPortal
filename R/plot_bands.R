# The class histogram (panel C): the grid cells of the month in each class, the counts above the bars.
#' @param row  the summary row of the month.
#' @param ymax the top of the y axis (fixed over the record so the bars are comparable during play; NULL: this month's maximum).
draw_bands <- function(row, style, ymax = NULL, main = sprintf("Grid cells by class, %s", style$units), cex_main = style$text$cex_main, cex_info = style$text$cex_info, cex_axis = style$text$cex_axis) {
  counts <- as.integer(row[style$bands$columns])
  top <- if (is.null(ymax) || ymax <= 0) max(counts, 1) else ymax
  bp <- barplot(counts, col = style$bands$colors, border = "gray30", ylim = c(0, top * 1.14),
                main = main, cex.main = cex_main, cex.axis = cex_axis, cex.lab = cex_axis, las = 1, ylab = "grid cells", yaxs = "i")
  # the class labels on two lines ("10k to" / "100k"), every one drawn (axis() would drop labels that touch)
  mtext(sub(" to ", " to\n", style$bands$labels, fixed = TRUE), side = 1, at = bp, line = 1.3, cex = 0.9 * cex_axis, padj = 0.5)
  text(bp, counts, labels = fmt_n(counts), pos = 3, cex = cex_info, xpd = NA)
  if (!isFALSE(style$frame)) box()
  invisible(bp)
}

#' The top of the class histogram axis, fixed over the viewer months (the bars comparable during play).
bands_ymax <- function(product) {
  if (is.null(product$style$bands)) return(NULL)
  S <- product$summary[product$summary$yrmo %in% product$viewer_months, product$style$bands$columns, drop = FALSE]
  max(as.matrix(S), 1)
}
