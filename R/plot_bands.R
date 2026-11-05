# The class histogram (panel C): the grid cells of the month in each class, the counts above the bars.
#' @param row  the summary row of the month.
#' @param ymax the top of the y axis (fixed over the record so the bars are comparable during play; NULL: this month's maximum).
draw_bands <- function(row, style, ymax = NULL, main = "", cex_main = style$text$cex_main, cex_info = style$text$cex_info) {
  counts <- as.integer(row[style$bands$columns])
  top <- if (is.null(ymax) || ymax <= 0) max(counts, 1) else ymax
  bp <- barplot(counts, names.arg = style$bands$labels, col = style$bands$colors, border = "gray30", ylim = c(0, top * 1.12),
                main = main, cex.main = cex_main, cex.names = 0.75 * cex_info, cex.axis = 0.75 * cex_info, las = 1, ylab = "", yaxs = "i")
  text(bp, counts, labels = fmt_n(counts), pos = 3, cex = 0.8 * cex_info, xpd = NA)
  mtext(sprintf("grid cells by class, %s", style$units), side = 3, line = 0.1, cex = 0.6 * cex_info, adj = 1)
  box()
  invisible(bp)
}
