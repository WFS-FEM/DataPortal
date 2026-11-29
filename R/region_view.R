# The regional view of the Dashboard (issue #19, from step 3): what the Dashboard shows of a region
# other than the whole domain. Everything that moves with the months comes from one table made once
# per region, monthly_table() over the viewer months (R/data_tables.R), the table a data download
# gives for the same region: so what the Dashboard says of a region is what the region's download
# says. Nothing is drawn per month: the map stays the pre-rendered picture of the whole map, and
# the numbers of the region are text laid over it and beside it.
# - The count box on the map: the image carries the count box of the whole domain; with a region,
#   an HTML box with the region's numbers is laid over it, in place (a "portal-count" message per
#   month; www/regionview.js). The place is the image's own box as the pre-render measured it
#   (measure_info_box(), R/cache.R: map_geometry.json).
# - The key information: info_lines_redtide(row, product, view) (R/summary.R).
# The whole domain has no view (NULL), and every caller then does what it did before this issue.

#' The view of a region: NULL for the whole domain and for a region that cannot be used (the
#' Dashboard then shows the whole domain); else the region's table over the viewer months.
#' @param rr a resolved region (region_resolve()).
#' @return NULL, or list(rr, type, label, head, table): the region; "box" or "cells"; its label
#'   ("the box 83.5W to 82W, 26.5N to 28N"); the heading of its count box; monthly_table() of the
#'   viewer months with the month as `yrmo`.
region_view <- function(product, rr) {
  if (is.null(rr) || !isTRUE(rr$ok) || identical(rr$region$type, "domain")) return(NULL)
  vm <- product$viewer_months
  tab <- monthly_table(product, rr, vm)
  tab$yrmo <- vm
  list(rr = rr, type = rr$region$type, label = region_label(rr), head = if (identical(rr$region$type, "box")) "In the box" else "In the drawn region", table = tab)
}

#' The row of a view's table for a month, or NULL for a month the product lacks.
view_row <- function(view, yrmo) {
  i <- if (is.null(view) || is.null(yrmo) || is.na(yrmo)) NA_integer_ else match(yrmo, view$table$yrmo)
  if (is.na(i)) NULL else view$table[i, , drop = FALSE]
}

#' The lines of the region's count box for a month: its heading, then the lines the map's own box
#' has (map_info_lines()), of the region's row; NULL without a view or for a month the product lacks.
count_box_lines <- function(view, yrmo, style) {
  row <- view_row(view, yrmo)
  if (is.null(row)) NULL else c(view$head, map_info_lines(row, style))
}

#' The message that shows the region's count box over the map's own (www/regionview.js), or hides
#' it (no view: the whole domain, a region that cannot be used; a month the product lacks; a cache
#' without the box's measure). The box covers the image's box, the largest of the months, and is
#' one line taller, for the heading: the lines of the region stand where the image's lines stand,
#' in the image's text size, and the heading takes the line above them, or, for a box in the upper
#' half of the picture, the first line, the others one line lower. A box measured by the app and
#' not by the pre-render is laid a tenth wider and a line's third taller, for fonts that differ.
#' @param geometry map_region(product, root): the size of the image (w, h) and its count box (info).
#' @param target   the id of the box's element.
#' @return list(id, show) and, when shown: lines; left, top, width and height as fractions of the
#'   picture; pad_left and pad_top, font and pitch in pixels of the picture.
count_box_message <- function(product, view, yrmo, geometry, target) {
  b <- geometry$info
  lines <- if (is.null(b)) NULL else count_box_lines(view, yrmo, product$style)
  if (is.null(lines)) return(list(id = target, show = FALSE))
  n <- length(lines)
  lower <- (b$top + b$bottom) / 2 > 0.5                                   # the image's box in the lower half: the heading above its lines
  block_top <- b$first - b$pitch / 2 - (if (lower) b$pitch else 0)       # the top of the heading's line
  margin <- if (identical(b$at, "prerender")) c(0, 0) else c(0.1 * (b$right - b$left), b$pitch / 3)
  left <- b$left; right <- b$right + margin[1]
  top <- min(b$top, block_top) - margin[2]; bottom <- max(b$bottom, block_top + n * b$pitch) + margin[2]
  list(id = target, show = TRUE, lines = I(lines), left = left, top = top, width = right - left, height = bottom - top,
       pad_left = (b$text_left - left) * geometry$w, pad_top = (block_top - top) * geometry$h, font = b$font, pitch = b$pitch * geometry$h)
}
