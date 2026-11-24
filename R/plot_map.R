# The map panel, lifted from the #18 comparison script of RedTideMaps (clip_months_hybrid_issue18.R:
# draw_panel, colorbar_legend, sample_legend) with every former global turned into an argument: the
# geometry (axes, limits, aspect, the land and no-data bitmaps), the palette (colors, breaks) and the
# style (colors, symbols, text sizes). Every function draws on the current device and reads nothing
# from disk. PLOT_VERSION (R/style.R) is bumped on any visual change.

#' The small cells/L color bar in the right margin of the current panel: the palette's colors from zero
#' to its last finite break (4M), with the style's ticks (cb$at, cb$labels; 0 at the foot of the bar,
#' whose whitish start stands for the white of exact zero on the map).
#' cb$scale "sqrt" spaces the bar by the square root of the value, so the low values (10k, 100k) have
#' room for their own ticks; the colors of the map are the same, only the bar's axis is stretched
#' ("linear", the default, spaces it by the value). cb$above ("4M+") adds a block of the palette's
#' top color above the bar, with that label.
draw_colorbar <- function(palette, cb, xlim, ylim, cex = 0.55, units = "cells/L") {
  op <- par(xpd = NA); on.exit(par(op))
  w <- diff(xlim); h <- diff(ylim)
  x1 <- xlim[2] + 0.02 * w; x2 <- xlim[2] + 0.07 * w; xt <- x2 + 0.018 * w
  n <- length(palette$colors)
  hi <- palette$breaks[n]                                   # the last finite break
  root <- identical(cb$scale, "sqrt")
  tr  <- function(v) { u <- pmin(pmax(v, 0) / hi, 1); if (root) sqrt(u) else u }
  inv <- function(u) hi * (if (root) u^2 else u)
  above_h <- if (is.null(cb$above)) 0 else 0.05 * h
  y0 <- ylim[1]; y1 <- ylim[2] - above_h
  rows <- 256
  cols <- palette$colors[findInterval(inv((seq_len(rows) - 0.5) / rows), palette$breaks, left.open = TRUE)]
  rasterImage(grDevices::as.raster(matrix(rev(cols), ncol = 1)), x1, y0, x2, y1, interpolate = FALSE)
  if (above_h > 0) {
    rect(x1, y1, x2, ylim[2], col = palette$colors[n], border = NA)
    segments(x1, y1, x2, y1, col = "white", lwd = 0.5)
    text(xt, (y1 + ylim[2]) / 2, cb$above, adj = 0, cex = cex)
  }
  rect(x1, y0, x2, ylim[2], border = "gray30", lwd = 0.5)
  ya <- y0 + tr(cb$at) * (y1 - y0)
  segments(x2, ya, x2 + 0.012 * w, ya, lwd = 0.5)
  text(xt, ya, cb$labels, adj = 0, cex = cex)
  text((x1 + x2) / 2, ylim[2] + 0.02 * h, if (is.null(cb$title)) units else cb$title, adj = c(0.5, 0), cex = cex)
}

#' The sample points of a month: zero counts as small dots, positives filled by class, translucent
#' (samples$alpha) with a thin translucent border (samples$border_alpha, samples$lwd) so overlaps show.
draw_sample_points <- function(pts, style, cex_pts = style$samples$cex) {
  if (is.null(pts) || nrow(pts) == 0) return(invisible(NULL))
  s <- style$samples
  z0 <- pts[pts$cells == 0, ]
  if (nrow(z0)) points(z0$lon, z0$lat, pch = s$zero_pch, cex = s$zero_cex, col = s$zero_color)
  pp <- pts[pts$cells > 0, ]
  if (nrow(pp)) {
    pp <- pp[order(pp$cells), ]   # the high counts on top
    k <- cut(pp$cells, style$bands$breaks, labels = FALSE, include.lowest = TRUE)
    points(pp$lon, pp$lat, pch = s$pch, bg = grDevices::adjustcolor(style$bands$colors[k], if (is.null(s$alpha)) 1 else s$alpha),
           col = grDevices::adjustcolor(s$border, if (is.null(s$border_alpha)) 1 else s$border_alpha), cex = cex_pts, lwd = if (is.null(s$lwd)) 0.5 else s$lwd)
  }
  invisible(NULL)
}

#' The legend of a samples panel, the count box and the class key in one: the samples and the positives
#' of the month, then one row per class with its symbol, its count and its label, the zero dot first
#' (samples$legend$zero names it). Placed by samples$legend$position and inset.
#' @param row the summary row of the month (n_samples, n_samples_pos, the sample class columns).
draw_sample_legend <- function(row, style, cex = style$samples$legend$cex) {
  lg <- style$samples$legend; s <- style$samples
  a <- function(col, alpha) grDevices::adjustcolor(col, if (is.null(alpha)) 1 else alpha)
  n <- length(style$bands$labels)
  counts <- c(row$n_samples - row$n_samples_pos, as.integer(row[style$bands$sample_columns]))
  rows <- c(sprintf("%s samples", fmt_n(row$n_samples)), sprintf("%s positives", fmt_n(row$n_samples_pos)),
            sprintf("%s %s", fmt_n(counts), c(if (is.null(lg$zero)) "0" else lg$zero, style$bands$labels)))
  legend(lg$position, legend = rows, pch = c(NA, NA, s$zero_pch, rep(s$pch, n)),
         pt.bg = c(NA, NA, NA, a(style$bands$colors, s$alpha)), col = c(NA, NA, s$zero_color, rep(a(s$border, s$border_alpha), n)),
         pt.cex = c(0, 0, if (is.null(lg$zero_cex)) 0.5 else lg$zero_cex, rep(1.2, n)), pt.lwd = if (is.null(s$lwd)) 0.5 else s$lwd,
         cex = cex, bg = "white", box.col = "gray60", inset = if (is.null(lg$inset)) 0.01 else lg$inset, x.intersp = 0.6, y.intersp = 0.95)
}

#' The empty frame every map panel draws in: the extent, the aspect, no axes. measure_map_region
#' (R/cache.R) opens the same frame to read the plot region the app's hover converts pointer positions with.
map_frame <- function(g) plot(NA, xlim = g$xlim, ylim = g$ylim, xlab = "", ylab = "", asp = g$asp, main = "", xaxs = "i", yaxs = "i", axes = FALSE)

#' The outline of a box laid over the map (the count box; the inset of an animation frame), from the
#' style's map$info$border: a color, or false for no outline (Holden, 23 Nov 2026: none on the red
#' tide maps); a style without the entry keeps the gray of the first design.
box_border <- function(style) {
  b <- style$map$info$border
  if (is.null(b)) "gray60" else if (isFALSE(b)) NA else b
}

#' A map panel: the land (wheat), the no-data water (the Atlantic-side box), the values in the pipeline
#' palette, optional sample points, the count box, the color bar.
#' @param v          the cell-order values of the month (NA off the domain), or NULL for a placeholder.
#' @param main       the title, drawn 0.6 lines above the panel, or 1.5 lines when a note is given.
#' @param note       a small left-aligned line under the title (the method of the month); the top margin needs 3.2 lines.
#' @param placeholder text to print instead of a map ("no map", "none").
#' @param info_pos, info_inset where the count box sits (a legend() keyword and inset): the middle of the left
#'        side by default; the main map puts it near the bottom-left corner (style map$info).
#' @param info_border the outline of the count box: a color, or NA for none (the style's map$info$border; box_border()).
#' @param frame   draw the black frame around the map (the style's "frame", TRUE unless the style says false).
draw_map <- function(v, geometry, palette, style, main = "", note = NULL, info = NULL, pts = NULL, cbar = TRUE, placeholder = NULL,
                     cex_main = style$text$cex_main, cex_info = style$text$cex_info, cex_pts = style$samples$cex, frame = !isFALSE(style$frame),
                     info_pos = "left", info_inset = 0.01, info_border = box_border(style)) {
  if (is.null(info_pos)) info_pos <- "left"
  if (is.null(info_inset)) info_inset <- 0.01
  g <- geometry
  map_frame(g)
  if (nzchar(main)) mtext(main, side = 3, line = if (is.null(note)) 0.6 else 1.5, cex = cex_main, font = 2)
  if (!is.null(note)) mtext(note, side = 3, line = 0.25, cex = style$text$cex_small, adj = 0)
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
  if (!is.null(info)) legend(info_pos, legend = info, bty = "o", bg = "white", box.col = info_border, cex = cex_info, inset = info_inset, x.intersp = 0.3, y.intersp = 0.9)
  if (cbar) draw_colorbar(palette, style$map$colorbar, g$xlim, g$ylim, cex = 0.9 * cex_info, units = style$units)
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
