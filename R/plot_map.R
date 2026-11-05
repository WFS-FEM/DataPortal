# The map panel, lifted from the #18 comparison script of RedTideMaps (clip_months_hybrid_issue18.R:
# draw_panel, colorbar_legend, sample_legend) with every former global turned into an argument: the
# geometry (axes, limits, aspect, the land and no-data bitmaps), the palette (colors, breaks) and the
# style (colors, symbols, text sizes). Every function draws on the current device and reads nothing
# from disk. PLOT_VERSION (R/style.R) is bumped on any visual change.

#' The small cells/L color bar in the right margin of the current panel.
draw_colorbar <- function(palette, cb, xlim, ylim, cex = 0.55, units = "cells/L") {
  op <- par(xpd = NA); on.exit(par(op))
  n <- 40; w <- diff(xlim)
  x1 <- xlim[2] + 0.02 * w; x2 <- xlim[2] + 0.065 * w
  yy <- seq(ylim[1], ylim[2], length.out = n + 1)
  rect(x1, yy[-(n + 1)], x2, yy[-1], col = palette$colors[1 + 10 * seq_len(n) - 4], border = NA)
  rect(x1, ylim[1], x2, ylim[2], border = "gray30", lwd = 0.5)
  lo <- palette$breaks[2] + 1; hi <- palette$breaks[length(palette$breaks) - 1]
  ya <- ylim[1] + (cb$at - lo) / (hi - lo) * diff(ylim)
  segments(x2, ya, x2 + 0.012 * w, ya, lwd = 0.5)
  text(x2 + 0.018 * w, ya, cb$labels, adj = 0, cex = cex)
  text((x1 + x2) / 2, ylim[2] + 0.02 * diff(ylim), if (is.null(cb$title)) units else cb$title, adj = c(0.5, 0), cex = cex)
}

#' The sample points of a month: zero counts as small dots, positives filled by class.
draw_sample_points <- function(pts, style, cex_pts = style$samples$cex) {
  if (is.null(pts) || nrow(pts) == 0) return(invisible(NULL))
  z0 <- pts[pts$cells == 0, ]
  if (nrow(z0)) points(z0$lon, z0$lat, pch = style$samples$zero_pch, cex = style$samples$zero_cex, col = style$samples$zero_color)
  pp <- pts[pts$cells > 0, ]
  if (nrow(pp)) {
    pp <- pp[order(pp$cells), ]   # the high counts on top
    k <- cut(pp$cells, style$bands$breaks, labels = FALSE, include.lowest = TRUE)
    points(pp$lon, pp$lat, pch = style$samples$pch, bg = style$bands$colors[k], col = style$samples$border, cex = cex_pts, lwd = 0.5)
  }
  invisible(NULL)
}

#' The class legend of a samples panel.
draw_sample_legend <- function(style, cex = style$samples$legend$cex) {
  lg <- style$samples$legend
  legend(lg$position, legend = style$bands$labels, pt.bg = style$bands$colors, pch = style$samples$pch, pt.cex = 0.9,
         cex = cex, title = lg$title, bg = "white", box.col = "gray60")
}

#' A map panel: the land (wheat), the no-data water (the Atlantic-side box), the values in the pipeline
#' palette, optional sample points, the count box, the color bar.
#' @param v          the cell-order values of the month (NA off the domain), or NULL for a placeholder.
#' @param placeholder text to print instead of a map ("no map", "none").
draw_map <- function(v, geometry, palette, style, main = "", info = NULL, pts = NULL, cbar = TRUE, placeholder = NULL,
                     cex_main = style$text$cex_main, cex_info = style$text$cex_info, cex_pts = style$text$cex_pts, frame = TRUE) {
  g <- geometry
  plot(NA, xlim = g$xlim, ylim = g$ylim, xlab = "", ylab = "", asp = g$asp, main = main, cex.main = cex_main, xaxs = "i", yaxs = "i", axes = FALSE)
  rect(g$xlim[1], g$ylim[1], g$xlim[2], g$ylim[2], col = style$map$sea, border = NA)
  image(g$xs, g$ys, g$land_z, col = style$map$land, add = TRUE, useRaster = TRUE)
  image(g$xs, g$ys, g$nodata_z, col = style$map$nodata, add = TRUE, useRaster = TRUE)
  if (!is.null(v) && is.null(placeholder)) {
    # useRaster embeds the grid as a bitmap, as the pipeline PDFs do
    image(g$xs, g$ys, to_z(v, g$ncols, g$nrows), breaks = palette$breaks_img, col = palette$colors, add = TRUE, useRaster = TRUE)
  } else if (!is.null(placeholder)) {
    text(mean(g$xlim), mean(g$ylim), placeholder, cex = cex_main, col = style$map$placeholder)
  }
  draw_sample_points(pts, style, cex_pts)
  if (!is.null(info)) legend("left", legend = info, bty = "o", bg = "white", box.col = "gray60", cex = cex_info, inset = 0.01, x.intersp = 0.3, y.intersp = 0.9)
  if (cbar) draw_colorbar(palette, style$map$colorbar, g$xlim, g$ylim, cex = 0.85 * cex_info, units = style$units)
  if (frame) box(col = "black", lwd = 1)
  invisible(NULL)
}

#' Write a PNG with the current device settings: ragg when installed (faster, stable fonts), else cairo.
#' The file is written beside its final name and renamed into place.
render_png <- function(file, width, height, res, expr) {
  tmp <- sub("[.]png$", "_tmp.png", file)
  if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png(tmp, width = width, height = height, res = res, background = "white")
  else grDevices::png(tmp, width = width, height = height, res = res, type = "cairo", bg = "white")
  err <- tryCatch({ force(expr); NULL }, error = function(e) e, finally = invisible(grDevices::dev.off()))
  if (!is.null(err)) { unlink(tmp); stop("Rendering failed: ", file, " (", conditionMessage(err), ")", call. = FALSE) }
  if (file.exists(file) && !file.remove(file)) { warning("Could not replace ", file, " (open in a viewer?); the new file is ", tmp, call. = FALSE); return(invisible(tmp)) }
  file.rename(tmp, file)
  invisible(file)
}
