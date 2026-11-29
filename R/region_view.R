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
# - The series (step 4): the one picture that is drawn for a region, once per region and metric, from
#   the same table (region_series()); the month line, the slider and the hover tips are the ones of
#   the whole domain's series (R/mod_series.R, www/series.js, www/hover.js), with the region's numbers.
#   The picture lives in the session's store (region_store()): a folder of the session under
#   tempdir(), served by one resource path, gone when the session ends. Nothing is written to cache/.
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

# ---- the session's store of the pictures drawn for a region (step 4) ----

#' The prefix of the store's URLs and the folder it serves: app.R registers the two once
#' (region_store_register()). Under tempdir(), since the app's own folder may be read-only on a host;
#' never under cache/, which holds the pre-rendered pictures of the whole domain alone.
REGION_STORE_PREFIX <- "regional"
region_store_root <- function() file.path(tempdir(), "wfs_portal_regional")
region_store_register <- function() {
  dir.create(region_store_root(), recursive = TRUE, showWarnings = FALSE)
  shiny::addResourcePath(REGION_STORE_PREFIX, region_store_root())
}

#' The store of one session: a folder of its own under the root, named at random, and in it one
#' folder per region (r1, r2, ...), so the address of a picture names the region it was drawn for
#' and a picture is never replaced under an address the browser holds. A region's folder is
#' deleted one change of region late, so a message already sent does not point at a missing file;
#' the session's folder goes when the session ends. The whole domain between two visits of the same
#' region does not count as a change: its pictures are the cache's.
#' @param session the session (its onSessionEnded() removes the folder).
#' @return list(home; file(view, name), the path of a picture of the view's region; url(view, name),
#'   its address; get(view, name) and set(view, name, value), what was kept with a picture drawn
#'   for this region (the geometry of a series), NULL when it is not drawn yet).
region_store <- function(session, root = region_store_root()) {
  dir.create(root, recursive = TRUE, showWarnings = FALSE)
  home <- tempfile("s", tmpdir = root); id <- basename(home)
  n <- 0L; held <- NULL; before <- NULL; kept <- list()
  folder <- function(view) {
    sig <- list(view$type, view$label, view$rr$cells, view$rr$inside)
    if (!identical(sig, held)) {
      if (!is.null(before)) unlink(file.path(home, before), recursive = TRUE)
      before <<- if (n > 0L) paste0("r", n) else NULL
      n <<- n + 1L; held <<- sig; kept <<- list()
      dir.create(file.path(home, paste0("r", n)), recursive = TRUE, showWarnings = FALSE)
    }
    paste0("r", n)
  }
  session$onSessionEnded(function() unlink(home, recursive = TRUE))
  list(home = home,
       file = function(view, name) file.path(home, folder(view), name),
       url = function(view, name) paste(REGION_STORE_PREFIX, id, folder(view), name, sep = "/"),
       get = function(view, name) { folder(view); kept[[name]] },
       set = function(view, name, value) { folder(view); kept[[name]] <<- value; invisible(value) })
}

# ---- the region's series (step 4) ----

#' The title of a region's series: the metric, then the region, "Total exposure in the box 83.5W to
#' 82W, 26.5N to 28N". The metric is its label in the style up to the first comma, which leaves out
#' what the label says of the whole domain ("Total exposure, summed over the Gulf domain"); the
#' style file itself does not change.
region_series_title <- function(product, view, metric) sprintf("%s in %s", sub(",.*$", "", product$style$series$metrics[[metric]]$label), view$label)

#' Draw the series of a region for a metric on the open device: draw_series(), the function of the
#' whole domain's series, with the region's column of the view's table in the place of the
#' summary's (the eras shaded, the legend, the January ticks as there), under the region's title.
#' @return invisibly the geometry draw_series() returns (the month line and the slider).
draw_view_series <- function(product, view, metric) {
  st <- product$style; vm <- product$viewer_months
  S <- product$summary[match(vm, product$summary$yrmo), , drop = FALSE]
  S[[metric]] <- view$table[[metric]]
  M <- product$months[match(vm, product$months$yrmo), , drop = FALSE]
  geom <- draw_series(S, M, st, metric = metric, viewer_months = vm, at = NULL, title = FALSE)
  graphics::mtext(region_series_title(product, view, metric), side = 3, line = 0.6, cex = st$text$cex_main, font = 2)   # where draw_series() prints its own title
  invisible(geom)
}

#' The series of a region for a metric, as the app shows it: the picture, drawn once per region and
#' metric into the session's store at the size of the cache's series, and what the series' message
#' needs with it. NULL without a view or a store, and for a metric the region's table does not
#' hold: the whole domain's series then stays.
#' @return list(src, the picture's address; geom, the geometry of the month line and the slider;
#'   title; values, the metric over the viewer months, for the hover tips), or NULL.
region_series <- function(product, view, metric, store) {
  if (is.null(view) || is.null(store) || is.null(product$style$series$metrics[[metric]]) || is.null(view$table[[metric]])) return(NULL)
  name <- sprintf("series_%s.png", metric)
  geom <- store$get(view, name)
  if (is.null(geom)) {
    t0 <- Sys.time(); sz <- panel_size(product, "series")
    render_png(store$file(view, name), sz$w, sz$h, sz$res, { graphics::par(mar = PANEL_MAR$series); geom <- draw_view_series(product, view, metric) })
    store$set(view, name, geom)
    if (nzchar(Sys.getenv("WFS_PORTAL_PROFILE", ""))) cat(sprintf("draw series %s of %s: %.0f ms\n", metric, view$label, 1000 * as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }
  list(src = store$url(view, name), geom = geom, title = region_series_title(product, view, metric), values = view$table[[metric]])
}
