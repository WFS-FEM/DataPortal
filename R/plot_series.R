# The record series (panel B): one metric of the summary over the viewer months, the clip source shaded
# by era, January ticks labeled by year, minor ticks at months; the month shown marked by a vertical
# line (drawn here for a static figure; positioned by the app over the once-rendered image).
#' @param summary  the summary table of the product.
#' @param months   the months table of the product.
#' @param style    the style (series$metrics, series$era, series$line, series$month_line).
#' @param metric   the summary column to draw (a name of style$series$metrics).
#' @param viewer_months the months to draw (the placeholders left out).
#' @param at       a yrmo to mark with the month line, or NULL.
#' @return invisibly the series geometry: the normalized device coordinates x0, x1 (the centers of the
#'   first and last month) and y0, y1 of the plot region, for the app's CSS month line.
draw_series <- function(summary, months, style, metric = style$series$default, viewer_months = months$yrmo[!months$placeholder], at = NULL,
                        cex_axis = 0.8, cex_lab = 0.9) {
  m <- style$series$metrics[[metric]]
  if (is.null(m)) stop("Unknown series metric: ", metric, call. = FALSE)
  keep <- summary$yrmo %in% viewer_months
  y <- summary[[metric]][keep] / m$divisor
  idx <- seq_len(sum(keep)); mm <- months[keep, ]; use <- summary$use[keep]
  plot(idx, y, type = "n", xlab = "", ylab = m$label, xaxt = "n", las = 1, cex.axis = cex_axis, cex.lab = cex_lab, xaxs = "i", xlim = c(0.5, length(idx) + 0.5))
  usr <- par("usr")
  era <- style$series$era
  if (!is.null(era)) {
    cols <- vapply(use, function(u) { e <- era[[u]]; if (is.null(e)) NA_character_ else grDevices::adjustcolor(e[[1]], as.numeric(e[[2]])) }, character(1))
    rect(idx - 0.5, usr[3], idx + 0.5, usr[4], col = cols, border = NA)
  }
  lines(idx, y, col = style$series$line, lwd = 1)
  jan <- which(mm$month == 1)
  axis(1, at = idx, labels = FALSE, tck = -0.01)
  axis(1, at = jan, labels = FALSE, tck = -0.025)
  step <- if (length(jan) > 24) 5 else if (length(jan) > 12) 2 else 1
  lab <- jan[seq(1, length(jan), step)]
  axis(1, at = lab, labels = mm$year[lab], tick = FALSE, cex.axis = cex_axis, line = -0.3)
  if (!is.null(at) && at %in% mm$yrmo) abline(v = match(at, mm$yrmo), col = style$series$month_line, lwd = 1.5)
  box()
  invisible(list(x0 = grconvertX(1, "user", "ndc"), x1 = grconvertX(length(idx), "user", "ndc"),
                 y0 = grconvertY(usr[3], "user", "ndc"), y1 = grconvertY(usr[4], "user", "ndc"), n = length(idx)))
}
