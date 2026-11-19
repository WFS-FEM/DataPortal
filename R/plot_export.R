# The drawings that exist only for the exports (issue #2): the footer strip every exported figure
# carries and the map of a month as an export page. They draw on the current device and read nothing
# from disk; R/export.R opens the devices. No cached panel is drawn differently: the map is
# draw_panel()'s main panel as the cache renders it, above the strip.

FOOTER_CEX <- 0.6           # the footer text relative to the 12 points of the devices: 7.2 pt
FOOTER_CEX_MIN <- 0.45      # the smallest it shrinks to (5.4 pt); a line still too long then wraps
FOOTER_PITCH <- 0.25        # the height of a footer row in inches per unit of cex: 1.5 times the text size
FOOTER_SIDE <- 0.012        # the side margin of the strip, as a fraction of the width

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
#' @param width_in the width of the figure in inches.
#' @return list(rows, cex, inches): the rows to print, their text size and the height of the strip;
#'   NULL without lines.
footer_layout <- function(lines, width_in) {
  if (!length(lines)) return(NULL)
  room <- (1 - 2 * FOOTER_SIDE) * width_in
  cur <- grDevices::dev.cur()
  grDevices::pdf(NULL)
  on.exit({ grDevices::dev.off(); if (cur > 1) grDevices::dev.set(cur) })
  plot.new()
  unit <- function(x) strwidth(x, units = "inches", cex = 10) / 10   # the width at cex 1; the PDF device sets whole point sizes, so measured large and scaled
  widest <- max(unit(lines)) * FOOTER_CEX
  cex <- if (widest <= room) FOOTER_CEX else max(FOOTER_CEX_MIN, FOOTER_CEX * room / widest)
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
draw_footer <- function(footer, col = "gray30") {
  f <- as_footer(footer)
  if (is.null(f)) return(invisible(NULL))
  din <- par("din"); n <- length(f$rows); cex <- f$cex
  room <- (1 - 2 * FOOTER_SIDE) * din[1]
  w <- max(strwidth(f$rows, units = "inches", cex = cex / par("cex")))
  if (w > room) cex <- cex * room / w
  y <- (f$inches - (seq_len(n) - 0.5) * f$inches / n) / din[2]   # the row centers, as fractions of the device height
  text(grconvertX(FOOTER_SIDE, "ndc", "user"), grconvertY(y, "ndc", "user"), f$rows, adj = c(0, 0.5), cex = cex / par("cex"), col = col, xpd = NA)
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
