# The samples panel (panel D): the month's FWC samples on the land bitmap, zero counts as small dots,
# positives filled by class (translucent, so overlapping points show), and one legend near the
# bottom-left corner that is the count box and the class key in one (draw_sample_legend); "no samples"
# when the month has none.
#' @param row the summary row of the month, for the legend's counts (NULL: no legend).
draw_samples <- function(pts, geometry, style, main = "", row = NULL, cex_main = style$text$cex_main, cex_info = style$text$cex_info, cex_pts = style$samples$cex) {
  if (is.null(pts) || nrow(pts) == 0) {
    draw_map(NULL, geometry, NULL, style, main = main, placeholder = "no samples", cbar = FALSE, cex_main = cex_main)
    return(invisible(NULL))
  }
  draw_map(NULL, geometry, NULL, style, main = main, pts = pts, cbar = FALSE, cex_main = cex_main, cex_info = cex_info, cex_pts = cex_pts)
  if (!is.null(row)) draw_sample_legend(row, style, cex = style$samples$legend$cex)
  invisible(NULL)
}
