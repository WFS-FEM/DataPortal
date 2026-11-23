# The drawings that exist only for the exports (issue #2): the footer strip every exported figure
# carries, the map of a month as an export page, and the year pages of the PDF (twelve maps a page,
# then a closing page with the attribution). They draw on the current device and read nothing from
# disk; R/export.R opens the devices. No cached panel is drawn differently: the map is draw_panel()'s
# main panel as the cache renders it, above the strip.

FOOTER_CEX <- 0.6           # the footer text relative to the 12 points of the devices: 7.2 pt
FOOTER_CEX_MIN <- 0.45      # the smallest it shrinks to (5.4 pt); a line still too long then wraps
FOOTER_PITCH <- 0.25        # the height of a footer row in inches per unit of cex: 1.5 times the text size
FOOTER_SIDE <- 0.012        # the side margin of the strip, as a fraction of the width

#' Text as the current device needs it. R's PDF device draws "-" as a minus sign (its encodings put
#' the minus at that code), which reads oddly in a date or a repository name and does not copy out of
#' the file as a hyphen. On that device the hyphens are sent as the encodings' other hyphen (code 173),
#' which viewers draw, and read back, as a plain hyphen. Every other device gets the text as it is.
#' For the text of the export pages, which print no negative numbers.
device_text <- function(x) if (identical(names(grDevices::dev.cur()), "pdf")) gsub("-", "\u00ad", x, fixed = TRUE) else x

#' Break a line that is wider than the room into rows. A line of parts separated by " | " breaks
#' between parts (the row ends with the separator); any other line, and a part too long by itself,
#' breaks between words.
#' @param width a function giving the width of a string in the units of `room`.
wrap_measured <- function(line, room, width) {
  if (width(line) <= room) return(line)
  piped <- grepl(" | ", line, fixed = TRUE)
  sep <- if (piped) " | " else " "
  open <- if (piped) " |" else ""   # what a row ends with when more follows
  tok <- strsplit(line, sep, fixed = TRUE)[[1]]
  if (length(tok) < 2) return(line)
  rows <- character(0); cur <- tok[1]
  for (t in tok[-1]) {
    longer <- paste(cur, t, sep = sep)
    if (width(paste0(longer, open)) <= room) cur <- longer
    else { rows <- c(rows, paste0(cur, open)); cur <- t }
  }
  rows <- c(rows, cur)
  if (piped) unlist(lapply(rows, wrap_measured, room = room, width = width)) else rows
}

#' The layout of a footer on a figure of a given width, decided before the device is opened (the
#' device is taller than its figure by the strip, so the figure keeps the size the style gives it).
#' The lines share one text size: FOOTER_CEX where the longest fits the width, else smaller, down to
#' FOOTER_CEX_MIN, where a line still too long wraps onto further rows. Measured with the font metrics
#' of the PDF device (Helvetica), which need no file and run about 1% wider than the image devices' text.
#' @param lines    the footer's lines (export_footer(product)).
#' @param width_in the width of the figure in inches (a page: the width between its margins).
#' @param cex_min  the smallest text size before a line wraps.
#' @return list(rows, cex, inches): the rows to print, their text size and the height of the strip;
#'   NULL without lines.
footer_layout <- function(lines, width_in, cex_min = FOOTER_CEX_MIN) {
  if (!length(lines)) return(NULL)
  room <- (1 - 2 * FOOTER_SIDE) * width_in
  cur <- grDevices::dev.cur()
  grDevices::pdf(NULL)
  on.exit({ grDevices::dev.off(); if (cur > 1) grDevices::dev.set(cur) })
  plot.new()
  unit <- function(x) strwidth(x, units = "inches", cex = 10) / 10   # the width at cex 1; the PDF device sets whole point sizes, so measured large and scaled
  widest <- max(unit(lines)) * FOOTER_CEX
  cex <- if (widest <= room) FOOTER_CEX else max(cex_min, FOOTER_CEX * room / widest)
  rows <- unlist(lapply(lines, wrap_measured, room = room * (1 + 1e-9), width = function(x) unit(x) * cex))
  list(rows = rows, cex = cex, inches = length(rows) * FOOTER_PITCH * cex)
}

#' A footer as a layout: a layout as it is; plain lines as rows at FOOTER_CEX (no wrapping); NULL for none.
as_footer <- function(footer) {
  if (!length(footer)) return(NULL)
  if (is.character(footer)) return(list(rows = footer, cex = FOOTER_CEX, inches = length(footer) * FOOTER_PITCH * FOOTER_CEX))
  footer
}

#' The strip of a footer in inches, and in margin lines of the current device (for par(oma)); 0 without a footer.
footer_inches <- function(footer) { f <- as_footer(footer); if (is.null(f)) 0 else f$inches }
footer_rows <- function(footer) footer_inches(footer) / par("csi")

#' The footer of an export, in the strip at the foot of the device (par(oma) holds footer_rows(footer)
#' lines for it): one small gray row per line, left-aligned, each centered in its share of the strip.
#' Placed in device coordinates, so the rows sit the same under one panel and under a layout of many.
#' Where the device's font runs wider than the layout measured, the text shrinks to the width.
#' @param footer a footer_layout(), or plain lines.
#' @param margin the margin of a page in inches: the strip sits inside it (0 for an image, whose strip
#'   runs to the edges of the device).
draw_footer <- function(footer, col = "gray30", margin = 0) {
  f <- as_footer(footer)
  if (is.null(f)) return(invisible(NULL))
  din <- par("din"); rows <- device_text(f$rows); n <- length(rows); cex <- f$cex
  x <- if (margin > 0) margin / din[1] else FOOTER_SIDE   # the left edge as a fraction of the width: a page's margin, or a small inset from the edge of an image
  room <- (1 - 2 * x) * din[1]
  w <- max(strwidth(rows, units = "inches", cex = cex / par("cex")))
  if (w > room) cex <- cex * room / w
  y <- (margin + f$inches - (seq_len(n) - 0.5) * f$inches / n) / din[2]   # the row centers, as fractions of the device height
  text(grconvertX(x, "ndc", "user"), grconvertY(y, "ndc", "user"), rows, adj = c(0, 0.5), cex = cex / par("cex"), col = col, xpd = NA)
  invisible(NULL)
}

#' The map of a month as an export page: the main panel as the cache draws it (the month as the
#' title, the count box, the color bar), above the footer strip.
#' @param footer the footer (a footer_layout(), or plain lines), or NULL for none.
draw_export_map <- function(product, yrmo, footer = NULL) {
  op <- par(oma = c(footer_rows(footer), 0, 0, 0)); on.exit(par(op))
  draw_panel(product, "main", yrmo)
  draw_footer(footer)
  invisible(NULL)
}

#' The inset of an animation frame (issue #15): its width and height as fractions of the map's plot
#' region, the gap between it and the count box (a fraction of the region's height), its text relative
#' to the 12 points of the devices (7.4 pt), its margins in lines of that text (bottom, left, top,
#' right) and the width of its month line.
GIF_INSET <- list(w = 0.40, h = 0.22, gap = 0.012, cex = 0.62, mar = c(1.7, 3.3, 1.5, 0.7), lwd_month = 2.5)

#' The series metric of the inset: the product's total (the exposure) where the style has a series
#' for it, else the style's default metric; NULL for a product without a series.
gif_inset_metric <- function(product) {
  s <- product$style$series
  if (is.null(s)) return(NULL)
  if (!is.null(product$total_column) && product$total_column %in% names(s$metrics)) product$total_column else s$default
}

#' The frame of an animation (issue #15): the map of a month as the cache draws its main panel (the
#' month as the title, the count box, the color bar), with the record series of the product's total
#' as an inset in the bottom-left of the map: a line over time on a white background, without the
#' shading by era of the app's series, the month of the frame marked by a thick red line (Holden, 23
#' Nov 2026). The inset sits in a box like the count box's, directly above it and aligned with its
#' left edge (place = "above"), or in the corner with the count box above it (place = "corner"). It
#' has the same place and size in every frame. A product without a series gets the map alone.
#' @param months the months of the inset's time axis: the whole record (the default), or the months
#'   of the animation.
#' @param footer the footer in a strip under the frame (a footer_layout(), or plain lines), or NULL.
#' @return invisibly the inset's box: `ndc`, as fractions of the device (x1, x2, y1, y2), and `usr`,
#'   the same in the map's coordinates (longitude, latitude); both NULL without an inset.
draw_gif_frame <- function(product, yrmo, footer = NULL, months = product$viewer_months, place = c("above", "corner")) {
  place <- match.arg(place)
  p <- product; st <- p$style; g <- p$geometry
  row <- p$summary[p$summary$yrmo == yrmo, ]
  if (nrow(row) != 1) stop("No summary row for ", yrmo, call. = FALSE)
  op <- par(no.readonly = TRUE); on.exit(par(op))
  par(oma = c(footer_rows(footer), 0, 0, 0), mar = PANEL_MAR$main)
  info <- map_info_lines(row, st)
  map_frame(g)                                   # the empty frame: the boxes are measured on it, the map is drawn into it
  b <- gif_inset_box(p, info, place)
  par(new = TRUE)
  draw_map(p$values[, yrmo], g, p$palette, st, main = month_name(yrmo), info = info, info_pos = b$info_pos, info_inset = b$info_inset, cbar = TRUE)
  draw_footer(footer)
  if (!is.null(b$fig)) draw_gif_inset(p, yrmo, b$fig, months)
  invisible(b[c("ndc", "usr")])
}

#' The box of the inset, measured on the current device, which holds the empty map frame of the main
#' panel (par(mar = PANEL_MAR$main); map_frame()). The count box is measured as draw_map() places it
#' (the style's map$info): its left edge and its height are the same in every month, its width is not.
#' place "above": the inset directly above the count box, aligned with its left edge. place "corner":
#' the inset where the count box is, and the count box moved above it.
#' @param info the lines of the count box (map_info_lines()).
#' @return list(fig, ndc, usr, info_pos, info_inset): the inset's box (x1, x2, y1, y2) as par(fig = )
#'   takes it (fractions of the device inside its outer margins, where a footer strip lies), as
#'   fractions of the whole device, and in the map's coordinates, all NULL for a product without a
#'   series; where the count box goes (the legend() keyword and inset draw_map() takes).
gif_inset_box <- function(product, info, place = "above") {
  st <- product$style; k <- GIF_INSET
  pos <- if (is.null(st$map$info$position)) "left" else st$map$info$position
  inset <- if (is.null(st$map$info$inset)) c(0.01, 0.01) else rep_len(st$map$info$inset, 2)
  if (is.null(gif_inset_metric(product))) return(list(fig = NULL, ndc = NULL, usr = NULL, info_pos = pos, info_inset = inset))
  usr <- par("usr"); w <- usr[2] - usr[1]; h <- usr[4] - usr[3]
  box <- legend(pos, legend = info, cex = st$text$cex_info, inset = inset, x.intersp = 0.3, y.intersp = 0.9, plot = FALSE)$rect
  corner <- identical(place, "corner")
  y0 <- if (corner) box$top - box$h else box$top + k$gap * h
  at <- c(box$left, box$left + k$w * w, y0, y0 + k$h * h)
  to <- function(unit) c(grconvertX(at[1:2], "user", unit), grconvertY(at[3:4], "user", unit))
  list(fig = to("nic"), ndc = to("ndc"), usr = at, info_pos = pos, info_inset = if (corner) c(inset[1], inset[2] + k$h + k$gap) else inset)
}

#' The inset of an animation frame, drawn over the current device in the box `fig` (as par(fig = )
#' takes it; gif_inset_box()): a white box with the count box's gray border, and in it the series of the inset's
#' metric over `months` without the eras (draw_series(eras = FALSE)), the month `yrmo` marked by the
#' month line, under a short title (the metric's label up to its first comma: "Total exposure").
draw_gif_inset <- function(product, yrmo, fig, months = product$viewer_months) {
  p <- product; st <- p$style; k <- GIF_INSET
  metric <- gif_inset_metric(p)
  par(fig = fig, new = TRUE, mar = c(0, 0, 0, 0))
  plot.new(); plot.window(xlim = c(0, 1), ylim = c(0, 1), xaxs = "i", yaxs = "i")
  rect(0, 0, 1, 1, col = "white", border = "gray60")
  par(fig = fig, new = TRUE, cex = k$cex, mar = k$mar, mgp = c(2.3, 0.45, 0), tcl = -0.3)
  draw_series(p$summary, p$months, st, metric = metric, viewer_months = months, at = yrmo, title = FALSE, eras = FALSE, lwd_month = k$lwd_month)
  mtext(sub(",.*$", "", st$series$metrics[[metric]]$label), side = 3, line = 0.35, adj = 0, font = 2, cex = k$cex)
  invisible(NULL)
}

#' The closing frame of an animation (issue #15), for a device of the frames' size: the product and
#' the span of the months, what the inset shows, the footer of the exports (who made the maps, the
#' data line, the funding), the bundle with its schema, the palette and the export date, as text at a
#' size that reads on a frame (9.6 pt), wrapped to the frame.
#' @param months the months of the animation.
draw_gif_credits <- function(product, months, date = Sys.Date()) {
  p <- product; st <- p$style
  op <- par(no.readonly = TRUE); on.exit(par(op))
  par(omi = rep(0.5, 4), mai = c(0, 0, 0, 0), cex = 1)
  plot.new()
  pin <- par("pin")
  plot.window(xlim = c(0, pin[1]), ylim = c(0, pin[2]), xaxs = "i", yaxs = "i")   # user units: inches from the bottom left of the text area
  y <- pin[2] - 0.5
  put <- function(lines, cex, font = 1, after = 0) {   # lines down the frame, then a space
    for (l in lines) { y <<- y - 1.4 * cex * 12 / 72; text(0, y, l, adj = c(0, 0), cex = cex, font = font) }
    y <<- y - after
  }
  para <- function(x, cex = 0.8) put(wrap_measured(x, pin[1], function(s) strwidth(s, cex = cex)), cex, after = 0.14)
  put(p$name, 1.6, font = 2, after = 0.06)
  put(sprintf("Monthly maps, %s to %s", month_name(months[1]), month_name(months[length(months)])), 1.1, after = 0.30)
  metric <- gif_inset_metric(p)
  if (!is.null(metric)) {
    m <- st$series$metrics[[metric]]
    para(sprintf("The inset on each map: %s, by month over the record%s. The red line marks the month of the map.",
                 sub("^(.)", "\\L\\1", m$label, perl = TRUE), if (is.null(m$ylab)) "" else sprintf(" (%s)", m$ylab)))
  }
  for (l in export_footer(p)) para(l)
  para(paste(c(bundle_line(p), palette_line(p), sprintf("Exported %s.", format(date, "%Y-%m-%d"))), collapse = " "))
  invisible(NULL)
}

#' The page of the year pages in inches: US letter, portrait (E9), a margin all around, the band of
#' the page title, the column of the color bar, and the smallest footer text (6 pt: the PDF device
#' sets whole point sizes).
YEAR_PAGE <- list(w = 8.5, h = 11, margin = 0.4, title = 0.42, bar = 0.95, footer_cex_min = 0.5)

#' The footer of a year page, laid out for the width between the page margins.
year_page_footer <- function(product) footer_layout(export_footer(product), YEAR_PAGE$w - 2 * YEAR_PAGE$margin, cex_min = YEAR_PAGE$footer_cex_min)

#' The maps of one year on one page: twelve small maps in calendar order, four rows of three (the
#' layout of fn.plot_redtide_stack() in RedTideMaps), each under its month and the exposure line of the
#' count box (E3); one color bar at the right; the product and the year as the page title; the footer
#' at the foot. A month without a map (a placeholder, or outside the record) says "no map". Each map is
#' drawn in a plot region of the map's own shape, so its frame sits on the map.
#' @param year   the year (a number or "2018").
#' @param footer the footer (year_page_footer(product)), or NULL for none.
draw_year_page <- function(product, year, footer = NULL) {
  p <- product; st <- p$style; g <- p$geometry; pg <- YEAR_PAGE
  months <- sprintf("%d%02d", as.integer(year), 1:12)
  op <- par(no.readonly = TRUE); on.exit(par(op))
  din <- par("din"); foot <- footer_inches(footer)
  par(omi = c(pg$margin + foot, pg$margin, pg$margin + pg$title, pg$margin))
  cell <- c((din[1] - 2 * pg$margin - pg$bar) / 3, (din[2] - 2 * pg$margin - pg$title - foot) / 4)   # a map cell, width and height
  layout(cbind(matrix(1:12, nrow = 4, byrow = TRUE), 13), widths = c(rep(cell[1], 3), pg$bar))
  par(cex = 1)   # layout() shrinks the base text size; the sizes below are fractions of the device's 12 points
  top <- 0.40; gap <- 0.05   # the room above a map for its two lines, and the least space around it
  ratio <- diff(g$xlim) / (g$asp * diff(g$ylim))   # the map's width over its height
  map_h <- min(cell[2] - top - gap, (cell[1] - 2 * gap) / ratio); map_w <- map_h * ratio
  par(mai = c(cell[2] - top - map_h, (cell[1] - map_w) / 2, top, (cell[1] - map_w) / 2))
  for (m in months) {
    has <- m %in% p$viewer_months
    draw_map(if (has) p$values[, m] else NULL, g, p$palette, st, placeholder = if (has) NULL else "no map", cbar = FALSE, cex_main = 0.9)
    mtext(device_text(month_short(m)), side = 3, line = 0.85, cex = 10 / 12, font = 2)
    if (has) mtext(device_text(map_info_lines(p$summary[p$summary$yrmo == m, ], st)[1]), side = 3, line = 0.2, cex = 7 / 12)
  }
  # the one color bar, beside the two middle rows
  par(mai = c(0, 0, 0, 0)); plot.new(); plot.window(xlim = c(0, 1), ylim = c(0, 1), xaxs = "i", yaxs = "i")
  draw_colorbar(p$palette, st$map$colorbar, xlim = c(-4, 0), ylim = c(0.27, 0.73), cex = 8 / 12, units = st$units)
  mtext(device_text(sprintf("%s, %s", p$name, year)), side = 3, outer = TRUE, line = 0.4, adj = 0, cex = 14 / 12, font = 2)
  draw_footer(footer, margin = pg$margin)
  invisible(NULL)
}

#' The closing page of the year pages: what the pages show, the attribution (the paragraphs of
#' ATTRIBUTION.md as plain text), the bundle and the export date, above the footer.
#' @param attribution the attribution paragraphs (attribution_text()).
draw_closing_page <- function(product, attribution, footer = NULL, date = Sys.Date()) {
  p <- product; pg <- YEAR_PAGE; u <- p$style$units
  op <- par(no.readonly = TRUE); on.exit(par(op))
  par(omi = c(pg$margin + footer_inches(footer), pg$margin, pg$margin, pg$margin), mai = c(0, 0, 0, 0), cex = 1)
  plot.new()
  pin <- par("pin")
  plot.window(xlim = c(0, pin[1]), ylim = c(0, pin[2]), xaxs = "i", yaxs = "i")   # user units: inches from the bottom left of the text area
  width <- min(pin[1], 6.5); y <- pin[2]
  put <- function(lines, cex, font = 1, after = 0) {   # lines down the page, then a space
    for (l in lines) { y <<- y - 1.4 * cex * 12 / 72; text(0, y, l, adj = c(0, 0), cex = cex, font = font) }
    y <<- y - after
  }
  para <- function(x, cex = 9 / 12) put(wrap_measured(device_text(x), width, function(s) strwidth(s, cex = cex)), cex, after = 0.10)
  put(device_text(sprintf("%s: about these pages", p$name)), 14 / 12, font = 2, after = 0.14)
  para(sprintf("Each page shows the twelve monthly maps of one year on one color scale (%s). Above each map are its month and its exposure: the sum of the map's values over its grid cells, in %s, without area weighting. A month without a map says \"no map\".", u, u))
  put("Attribution", 11 / 12, font = 2, after = 0.04)
  for (a in attribution) para(a)
  put("Data", 11 / 12, font = 2, after = 0.04)
  para(paste(c(bundle_line(p), palette_line(p), sprintf("Exported %s.", format(date, "%Y-%m-%d"))), collapse = " "))
  draw_footer(footer, margin = pg$margin)
  invisible(NULL)
}
