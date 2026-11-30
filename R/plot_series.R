# The record series (panel B): one metric of the summary over the viewer months, the clip source shaded
# by era with a small legend, the metric's label as the title (the style of every panel title), January
# ticks labeled by year, minor ticks at months; the month shown marked by a vertical line (drawn here
# for a static figure; positioned by the app over the once-rendered image).
#' @param summary  the summary table of the product.
#' @param months   the months table of the product.
#' @param style    the style (series$metrics, series$era, series$legend, series$line, series$month_line).
#' @param metric   the summary column to draw (a name of style$series$metrics).
#' @param viewer_months the months to draw (the placeholders left out).
#' @param at       a yrmo to mark with the month line, or NULL.
#' @param title    print the metric's label as the title.
#' @param eras     shade the months by the source that served them and print the era legend (the style's
#'   series$era and series$legend); FALSE leaves the background white, without the legend (the inset of
#'   an animation frame, issue #15).
#' @param lwd_month the width of the month line.
#' @return invisibly the series geometry: the normalized device coordinates x0, x1 (the centers of the
#'   first and last month) and y0, y1 of the plot region, for the app's CSS month line.
draw_series <- function(summary, months, style, metric = style$series$default, viewer_months = months$yrmo[!months$placeholder], at = NULL,
                        title = TRUE, cex_axis = style$text$cex_axis, cex_lab = style$text$cex_axis, cex_info = style$text$cex_info,
                        cex_main = style$text$cex_main, eras = TRUE, lwd_month = 2) {
  m <- style$series$metrics[[metric]]
  if (is.null(m)) stop("Unknown series metric: ", metric, call. = FALSE)
  keep <- summary$yrmo %in% viewer_months
  y <- summary[[metric]][keep] / m$divisor
  idx <- seq_len(sum(keep)); mm <- months[keep, ]; use <- summary$use[keep]
  # a series that is zero in every month (a region no bloom reached; issue #19) stands on an axis from 0 to 1, which
  # plot() would else draw from -1 to 1; any other series takes the axis plot() gives it, as before
  plot(idx, y, type = "n", xlab = "", ylab = if (is.null(m$ylab)) m$label else m$ylab, xaxt = "n", las = 1, cex.axis = cex_axis, cex.lab = cex_lab,
       xaxs = "i", xlim = c(0.5, length(idx) + 0.5), ylim = if (any(y != 0, na.rm = TRUE)) NULL else c(0, 1))
  usr <- par("usr")
  era <- if (isTRUE(eras)) style$series$era else NULL
  era_col <- function(u) { e <- era[[u]]; if (is.null(e)) NA_character_ else grDevices::adjustcolor(e[[1]], as.numeric(e[[2]])) }
  if (!is.null(era)) rect(idx - 0.5, usr[3], idx + 0.5, usr[4], col = vapply(use, era_col, character(1)), border = NA)
  lines(idx, y, col = style$series$line, lwd = 1.2)
  jan <- which(mm$month == 1)
  axis(1, at = idx, labels = FALSE, tck = -0.01)
  axis(1, at = jan, labels = FALSE, tck = -0.025)
  step <- if (length(jan) > 24) 5 else if (length(jan) > 12) 2 else 1
  lab <- jan[seq(1, length(jan), step)]
  axis(1, at = lab, labels = mm$year[lab], tick = FALSE, cex.axis = cex_axis, line = -0.3)
  if (!is.null(at) && at %in% mm$yrmo) abline(v = match(at, mm$yrmo), col = style$series$month_line, lwd = lwd_month)
  lg <- style$series$legend
  if (!is.null(era) && !is.null(lg) && length(lg$items)) {
    codes <- names(lg$items)
    legend(lg$position, legend = unlist(lg$items), fill = vapply(codes, era_col, character(1)), border = "gray50",
           cex = 0.85 * cex_info, bg = "white", box.col = "gray60")
  }
  if (title) mtext(m$label, side = 3, line = 0.6, cex = cex_main, font = 2)
  if (!isFALSE(style$frame)) box()
  invisible(list(x0 = grconvertX(1, "user", "ndc"), x1 = grconvertX(length(idx), "user", "ndc"),
                 y0 = grconvertY(usr[3], "user", "ndc"), y1 = grconvertY(usr[4], "user", "ndc"), n = length(idx)))
}
