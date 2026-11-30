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
# - The class histogram, the value histogram and the samples panel (step 5): the three pictures that
#   depend on the month. They are drawn for the region when the month settles (Holden's choice, D3):
#   nothing is drawn while the months run, the panels are marked as waiting meanwhile, and a frame
#   drawn once is kept in the session's store, so a month seen before shows at once
#   (draw_region_panel(), region_frame(); the pace is R/mod_product.R's).
# The whole domain has no view (NULL), and every caller then does what it did before this issue.

#' The view of a region: NULL for the whole domain and for a region that cannot be used (the
#' Dashboard then shows the whole domain); else the region's table over the viewer months.
#' @param rr a resolved region (region_resolve()).
#' @return NULL, or list(rr, type, label, head, name, table, samples): the region; "box" or "cells";
#'   its label ("the box 83.5W to 82W, 26.5N to 28N"); the heading of its count box; its short name,
#'   the sidebar's ("Box", "Drawn region"), for the titles of its panels; monthly_table() of the
#'   viewer months with the month as `yrmo`; and the rows of product$samples the region holds, by
#'   month (region_samples(), the rows the table counts; NULL for a product without samples).
region_view <- function(product, rr) {
  if (is.null(rr) || !isTRUE(rr$ok) || identical(rr$region$type, "domain")) return(NULL)
  vm <- product$viewer_months
  tab <- monthly_table(product, rr, vm)
  tab$yrmo <- vm
  box <- identical(rr$region$type, "box")
  rows <- if (is.null(product$samples)) NULL else { i <- region_samples(rr, product, vm); split(i, factor(product$samples$yrmo[i], levels = vm)) }
  list(rr = rr, type = rr$region$type, label = region_label(rr), head = if (box) "In the box" else "In the drawn region", name = if (box) "Box" else "Drawn region",
       table = tab, samples = rows)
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
#' 82W, 26.5N to 28N". The metric by its short name (series_metric_name(), R/mod_series.R), which
#' leaves out what the style's label says of the whole domain.
region_series_title <- function(product, view, metric) sprintf("%s in %s", series_metric_name(product, metric), view$label)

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

# ---- the region's three panels of a month (step 5) ----

#' The kinds of panel drawn for a region by month, by the name of their module in the product's
#' page: the class histogram, the value histogram and the samples panel.
REGION_PANEL_KINDS <- c(bands = "hist", dist = "dist", samples = "samples")

#' The title of a region's panel: the region by its short name, then the whole domain's title
#' ("Box: grid cells by class, cells/L", "Drawn region: FWC samples, September 2018").
region_panel_title <- function(product, view, kind, yrmo) {
  what <- switch(kind, hist = sprintf("grid cells by class, %s", product$style$units), dist = "grid cells by value", samples = sprintf("FWC samples, %s", month_name(yrmo)),
                 stop("No panel of a region of kind ", kind, call. = FALSE))
  sprintf("%s: %s", view$name, what)
}

#' The text size of a title that has to fit the open device: the style's size, or less for a title
#' wider than the picture (the titles of a region's panels are longer than the whole domain's). A
#' title is centered on the plot region, which the margins set off the picture's middle, so the room
#' is twice the shorter way from the plot region's middle to an edge of the picture. Call it once
#' the margins are set.
title_cex <- function(title, cex, room = 0.96) {
  w <- graphics::strwidth(title, units = "inches", cex = cex, font = 2)
  mid <- mean(graphics::par("plt")[1:2])
  have <- room * 2 * min(mid, 1 - mid) * graphics::par("din")[1]
  if (w > have) cex * have / w else cex
}

#' The outline of a region on the map frame of the open device (the samples panel): the box as
#' typed, or the edges between the cells a drawn region lists and the cells it does not, each run of
#' edges along one line drawn as one stroke, so that the dashes run on along it (as www/region.js
#' draws it over the app's maps).
draw_region_outline <- function(product, view, col = "#111111", lwd = 1.6, lty = 2) {
  rr <- view$rr
  if (identical(view$type, "box")) {
    b <- rr$region
    graphics::rect(b$west, b$south, b$east, b$north, border = col, lwd = lwd, lty = lty)
    return(invisible(NULL))
  }
  g <- product$grid; nc <- g$ncols; nr <- g$nrows; e <- as.numeric(g$extent); cw <- (e[2] - e[1]) / nc; ch <- (e[4] - e[3]) / nr
  m <- matrix(seq_len(nr * nc) %in% rr$inside, nrow = nr, ncol = nc, byrow = TRUE)   # m[row, col], the first row the northern one
  runs <- function(edge) { r <- rle(edge); end <- cumsum(r$lengths); cbind(start = end - r$lengths, end = end)[r$values, , drop = FALSE] }   # the runs of TRUE, as positions before and after
  for (k in 0:nr) {                                    # the lines between two rows, and the grid's north and south edges
    s <- runs((if (k > 0) m[k, ] else FALSE) != (if (k < nr) m[k + 1, ] else FALSE))
    if (nrow(s)) graphics::segments(e[1] + s[, "start"] * cw, e[4] - k * ch, e[1] + s[, "end"] * cw, e[4] - k * ch, col = col, lwd = lwd, lty = lty)
  }
  for (k in 0:nc) {                                    # the lines between two columns, and the grid's west and east edges
    s <- runs((if (k > 0) m[, k] else FALSE) != (if (k < nc) m[, k + 1] else FALSE))
    if (nrow(s)) graphics::segments(e[1] + k * cw, e[4] - s[, "start"] * ch, e[1] + k * cw, e[4] - s[, "end"] * ch, col = col, lwd = lwd, lty = lty)
  }
  invisible(NULL)
}

#' Draw a panel of a region for a month on the open device, with the plot functions and the margins
#' of the cache's panels (draw_panel(), R/cache.R) and the region's numbers in the place of the whole
#' domain's: the class histogram of the region's row of the view's table, on the month's own scale;
#' the value histogram of the region's cells; the samples the region holds, with its counts in the
#' legend and its outline on the map.
#' @param product the product, in the palette shown for the value histogram.
#' @param kind "hist", "dist" or "samples".
draw_region_panel <- function(product, view, kind, yrmo) {
  p <- product; st <- p$style
  row <- view_row(view, yrmo)
  if (is.null(row)) stop("No month ", yrmo, " in the region's table", call. = FALSE)
  if (is.null(PANEL_MAR[[kind]])) stop("Unknown panel kind: ", kind, call. = FALSE)
  graphics::par(mar = PANEL_MAR[[kind]])
  title <- region_panel_title(p, view, kind, yrmo); cex <- title_cex(title, st$text$cex_main)
  switch(kind,
    hist = draw_bands(row, st, main = title, cex_main = cex),
    dist = {
      v <- rep(NA_real_, nrow(p$values)); v[view$rr$cells] <- p$values[view$rr$cells, yrmo]
      draw_dist(v, p$palette, st, main = title, cex_main = cex)
    },
    samples = {
      i <- view$samples[[yrmo]]
      draw_samples(if (length(i)) p$samples[i, , drop = FALSE] else NULL, p$geometry, st, main = title, row = row, cex_main = cex)
      draw_region_outline(p, view)
    },
    stop("No panel of a region of kind ", kind, call. = FALSE))
  invisible(NULL)
}

#' The name of a region's frame in its folder of the store: the kind and the month, and for the
#' value histogram, which is drawn in the map's colors, the key of the palette shown.
region_frame_name <- function(product, kind, yrmo) if (kind %in% PALETTE_KINDS) sprintf("%s_%s_%s.png", kind, product$key, yrmo) else sprintf("%s_%s.png", kind, yrmo)

#' Is the frame of a region's panel for a month drawn already, in this session?
region_frame_drawn <- function(product, view, kind, yrmo, store) isTRUE(store$get(view, region_frame_name(product, kind, yrmo)))

#' The frame of a region's panel for a month, as the app shows it: drawn into the session's store
#' at the size of the cache's panel unless it is there already, and what the image's message needs.
#' @return list(src, alt, title): the picture's address, and the texts the cache's picture carries.
region_frame <- function(product, view, kind, yrmo, store) {
  name <- region_frame_name(product, kind, yrmo)
  if (!isTRUE(store$get(view, name))) {
    t0 <- Sys.time(); sz <- panel_size(product, kind)
    render_png(store$file(view, name), sz$w, sz$h, sz$res, draw_region_panel(product, view, kind, yrmo))
    store$set(view, name, TRUE)
    if (nzchar(Sys.getenv("WFS_PORTAL_PROFILE", ""))) cat(sprintf("draw %s %s of %s: %.0f ms\n", kind, yrmo, view$label, 1000 * as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }
  list(src = store$url(view, name), alt = sprintf("%s, %s, %s", kind, month_name(yrmo), view$label), title = month_name(yrmo))
}

#' What the Dashboard's image modules ask of a region's frames (R/mod_map.R, mod_image_server(...,
#' frames)), and the drawer that draws them when the month settles: one object per session, made by
#' the product's module (R/mod_product.R), which gives it the reactives.
#' - message(kind, product, yrmo, id, plain): the message of an image for a month. Without a view
#'   (the whole domain, a region that cannot be used, another page showing) and for a month the
#'   product lacks it is plain(), the message of before, with `wait = FALSE` only when the image
#'   was marked as waiting. With a view: the frame's picture when it is drawn already; else the
#'   image is marked as waiting once (`wait = TRUE`, the picture it shows stays, dimmed), and NULL
#'   when it is marked already: nothing is sent again while the months run.
#' - draw(v, product_of, yrmo, send): draws the frames the month lacks for the view v and sends each
#'   (the drawer's work, when the month and the region have settled); product_of(kind) gives the
#'   product in the palette the kind is drawn in, send(module, message) sends to a module's image.
#' @param view  a reactive: the view while the Dashboard shows (dash_view).
#' @param store the session's store.
#' @param kinds the kinds the product's page has, named by module (a subset of REGION_PANEL_KINDS).
region_frames <- function(view, store, kinds = REGION_PANEL_KINDS) {
  waiting <- stats::setNames(rep(FALSE, length(kinds)), unname(kinds))   # the images marked as waiting
  list(
    view = view, kinds = kinds,
    message = function(kind, product, yrmo, id, plain) {
      v <- view()
      if (is.null(v) || is.null(view_row(v, yrmo))) {
        msg <- plain()
        if (waiting[[kind]]) { msg$wait <- FALSE; waiting[[kind]] <<- FALSE }
        return(msg)
      }
      if (region_frame_drawn(product, v, kind, yrmo, store)) { waiting[[kind]] <<- FALSE; return(c(list(id = id), region_frame(product, v, kind, yrmo, store), list(wait = FALSE))) }
      if (waiting[[kind]]) return(NULL)
      waiting[[kind]] <<- TRUE
      list(id = id, wait = TRUE)
    },
    draw = function(v, product_of, yrmo, send) {
      if (is.null(v) || is.null(view_row(v, yrmo))) return(invisible(0L))
      n <- 0L
      for (module in names(kinds)) {
        kind <- kinds[[module]]; p <- product_of(kind)
        if (region_frame_drawn(p, v, kind, yrmo, store)) next
        f <- region_frame(p, v, kind, yrmo, store)
        waiting[[kind]] <<- FALSE
        send(module, c(f, list(wait = FALSE)))
        n <- n + 1L
      }
      invisible(n)
    },
    waiting = function() waiting)
}
