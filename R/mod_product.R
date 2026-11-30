# One product's panels, composed from product$panels in the dashboard's arrangement and sized to the
# window's height so that everything shows on one screen (www/portal.css: a CSS grid in the
# dashboard's proportions): the map with the key information and the thumbnails to its right, the
# class histogram, the value histogram and the samples across the middle, the series across the
# bottom. The panels follow the month at most ten times a second (a drag on the series or a held
# arrow key changes it faster than that); the browser is told which images to preload (the next 24
# and the previous 6 months of every kind) at most once a second; with site$preload_all the whole
# record is queued once.
#' @param layout "auto" (the dashboard's portrait arrangement on tall windows, a landscape one that fills a
#'        wide screen otherwise), "portrait" or "landscape" (site$layout).
mod_product_ui <- function(id, product, layout = "auto") {
  ns <- shiny::NS(id)
  has <- function(panel) panel %in% product$panels
  if (is.null(layout) || !(layout %in% c("auto", "portrait", "landscape"))) layout <- "auto"
  htmltools::div(class = paste("dash", layout),
    if (has("map")) dash_map_ui(id, product) else htmltools::div(class = "dash-map"),
    htmltools::div(class = "dash-side",
      if (has("info")) mod_info_ui(ns("info")),
      if (has("thumbs")) mod_thumbs_ui(ns("thumbs")),
      if (has("notes")) mod_notes_ui(ns("notes"))),
    htmltools::div(class = "dash-hist", if (has("bands")) mod_image_ui(ns("bands"), "hist")),
    htmltools::div(class = "dash-dist", if (has("dist")) mod_image_ui(ns("dist"), "dist")),
    htmltools::div(class = "dash-samples", if (has("samples")) mod_image_ui(ns("samples"), "samples")),
    htmltools::div(class = "dash-series", if (has("series")) mod_series_ui(ns("series"))))
}

#' The Dashboard's map as a map of the region (issue #19, step 2): the cell of the grid is also a
#' map's wrapper, as the one of the Data Export page is (class data-map), so the scripts of the
#' region find it: data-prefix names the region's inputs to the script that draws a region
#' (www/draw.js). No line reads the pointer's place: the map's hover tip gives it, with the cell's
#' value (www/hover.js; Holden, 28 Nov 2026), and the box under a drag, on this map and on the Data
#' Export page's. The image and its rules are not touched: it is fitted in the cell, so the
#' picture is smaller than its element, and the overlay lies in a box of its own (map-fit) that
#' www/regionview.js keeps on the rectangle the picture takes, from the picture's shape (data-w and
#' data-h, the style's size of the main panel). The overlay is empty until a region other than the
#' whole domain is chosen. The same box holds the region's count box (step 3; R/region_view.R),
#' not shown until a region has one.
dash_map_ui <- function(id, product) {
  ns <- shiny::NS(id); sz <- product$style$sizes$main
  htmltools::div(class = "dash-map data-map", `data-prefix` = region_inputs_prefix(id), `data-w` = sz$w, `data-h` = sz$h,
    mod_map_ui(ns("map")),
    htmltools::div(class = "map-fit",
      htmltools::tags$svg(id = ns("map-overlay"), class = "region-overlay", viewBox = "0 0 1 1", preserveAspectRatio = "none", `aria-hidden` = "true"),
      htmltools::div(id = ns("map-count"), class = "map-count", hidden = NA)))
}

#' The product's controls for the sidebar, under the month control: the region (issue #19; the app's
#' region, chosen once for every page), the series metric, then the Export button (issue #2).
mod_product_sidebar_ui <- function(id, product) {
  htmltools::tagList(
    mod_region_ui(shiny::NS(id, "region"), product),
    if ("series" %in% product$panels) mod_series_controls_ui(shiny::NS(id, "series"), product),
    mod_export_ui(shiny::NS(id, "export")))
}

#' The prefix of the inputs of a product's region (R/mod_region.R): "<id>-region-". A map's wrapper
#' carries it (data-prefix), and www/draw.js finds the region's inputs by it.
region_inputs_prefix <- function(id) shiny::NS(shiny::NS(id, "region"))("")

#' The product's Data page (issue #3; R/mod_data.R), a page of the navbar beside the maps.
mod_product_data_ui <- function(id, product, site = NULL) mod_data_ui(shiny::NS(id, "data"), product, site, region_prefix = region_inputs_prefix(id))

#' The palette control of a product with more than one palette (bundle schema 1.1), for the top of the
#' sidebar: with two palettes a toggle on one row, a palette named on each side (the default on the
#' left, where the toggle starts; "ROYGB | Red" for the red tide maps, the names from the style's
#' palette_labels); a select when there are more; nothing for a product with one palette.
mod_product_palette_ui <- function(id, product) {
  ns <- shiny::NS(id)
  alt <- setdiff(palette_names(product), product$palette_default)
  if (length(alt) == 1) htmltools::div(class = "palette-switch",
    htmltools::tags$label(class = "control-label", `for` = ns("palette_alt"), "Map palette"),
    htmltools::div(class = "palette-sides",
      htmltools::span(class = "palette-side palette-side-default", palette_label(product, product$palette_default)),
      bslib::input_switch(ns("palette_alt"), htmltools::span(class = "visually-hidden", sprintf("%s palette", palette_label(product, alt))), value = FALSE),
      htmltools::span(class = "palette-side palette-side-alt", palette_label(product, alt))))
  else if (length(alt) > 1) shiny::selectInput(ns("palette"), "Map palette", selected = product$palette_default, width = "100%",
                                               choices = stats::setNames(palette_names(product), vapply(palette_names(product), function(n) palette_label(product, n), character(1))))
}

#' The palette a session shows, from the product's palette control (mod_product_palette_ui): the other
#' palette when the switch is on, the selected one of several, else the default.
palette_shown <- function(product, input) {
  alt <- setdiff(palette_names(product), product$palette_default)
  if (length(alt) == 1 && isTRUE(input$palette_alt)) return(alt)
  if (length(alt) > 1 && !is.null(input$palette) && input$palette %in% palette_names(product)) return(input$palette)
  product$palette_default
}

#' @param root the app directory: the folder the cache lives under and the one that holds
#'   ATTRIBUTION.md for the exports (a temp folder in the tests).
#' @param nav  a reactive that gives the page the navbar shows (input$nav), or NULL: the map of the
#'   product's Data page follows the month only while that page shows (never without `nav`).
#' @param playing a reactive that says whether the months are playing (input$playing, www/keys.js), or
#'   NULL: a region's panels are not drawn while they play (issue #19, step 5).
mod_product_server <- function(id, product, month, site, jump = NULL, root = ".", nav = NULL, playing = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    has <- function(panel) panel %in% product$panels
    shown <- list(yrmo = shiny::throttle(month$yrmo, 100), index = month$index)   # the panels' pace
    # the palette variant shown: the map, the thumbnails and the value histogram follow it; the other panels do not change with the palette
    current <- shiny::reactive(with_palette(product, palette_shown(product, input)))
    # the dialog opens on the month the control shows, not the throttled one, and on the palette shown
    mod_export_server("export", product, month, site, root, palette = shiny::reactive(current()$palette_name), region = function() region$resolved())
    # the app's region (issue #19): chosen in the sidebar, the same for every page; the Data page downloads it
    region <- mod_region_server("region", product)
    # the Data page (issue #3): its map at the panels' pace, in the palette shown, while the page shows
    mod_data_server("data", product, shown, site, root, active = if (is.null(nav)) function() FALSE else shiny::reactive(identical(nav(), data_nav_value(product))), current = current, region = region)
    if (has("map")) mod_map_server("map", current, shown, root)
    on_dash <- function() is.null(nav) || is.null(nav()) || identical(nav(), product$id)   # the Dashboard shows (always, without `nav`)
    # the regional view (issue #19, step 3; R/region_view.R): the region's table over the viewer months, made once per region
    # and only when a panel of the Dashboard asks for it; NULL for the whole domain and for a region that cannot be used,
    # and then every panel does what it did before this issue. A region whose view fails shows the whole domain, and says so.
    view <- shiny::reactive({
      rr <- region$resolved()
      tryCatch(region_view(product, rr), error = function(e) {
        shiny::showNotification(sprintf("The Dashboard shows the whole domain: the region could not be read (%s)", conditionMessage(e)), type = "error")
        NULL
      })
    })
    # the region on the Dashboard's map (issue #19, step 2; www/region.js): what the Data page's map shows, the veil, the box
    # as typed or the outline of a drawn region, and the graticule. The whole domain draws nothing, so nothing is sent until
    # another region is chosen: a session that never chooses one sends what it sent before this issue. Sent while the
    # Dashboard shows, and when it shows again after the region changed on another page; never the same message twice.
    if (has("map")) {
      plot_region <- NULL; told <- NULL   # the geometry of the image, read at the first need; the last message sent
      shiny::observe({
        rr <- region$resolved(); given <- region$given()
        if (!on_dash() || (is.null(told) && identical(given$type, "domain"))) return()
        if (is.null(plot_region)) plot_region <<- map_region(product, root)
        msg <- region_overlay_message(product, given, rr, plot_region, session$ns("map-overlay"))
        if (identical(msg, told)) return()
        told <<- msg
        send_panel(session, "portal-region", msg)
      })
      # the region's count box over the map's own (step 3; www/regionview.js): its lines for the month shown, at the panels'
      # pace, while the Dashboard shows; hidden once when the view goes (the whole domain, a region that cannot be used) and
      # for a month the product lacks. A session that keeps the whole domain is sent nothing.
      counted <- FALSE   # the box shows
      shiny::observe({
        m <- shown$yrmo()
        if (!on_dash()) return()
        v <- view()
        if (is.null(v) && !counted) return()
        if (is.null(plot_region)) plot_region <<- map_region(product, root)
        msg <- count_box_message(product, v, m, plot_region, session$ns("map-count"))
        counted <<- isTRUE(msg$show)
        send_panel(session, "portal-count", msg)
      })
    }
    if (has("info")) mod_info_server("info", product, shown, view)
    if (has("notes")) mod_notes_server("notes", product, shown)
    if (has("thumbs")) mod_thumbs_server("thumbs", current, shown, jump, root)
    # the pictures drawn for a region live in the session's store; they are asked for only while the Dashboard shows (a stroke
    # on the Data page draws nothing), and never by a session that keeps the whole domain, whose pictures are the cache's
    # with the messages of before
    store <- region_store(session)
    dash_view <- shiny::reactive({
      rr <- region$resolved()
      if (!isTRUE(rr$ok) || identical(rr$region$type, "domain") || !on_dash()) NULL else view()
    })
    # the region's class histogram, value histogram and samples panel (step 5): drawn when the month settles (D3). At the
    # panels' pace an image shows the region's frame of the month when the session has drawn it, and else is marked as
    # waiting, keeping its picture, dimmed (www/panels.js); the drawer below draws what the month lacks once neither the
    # month nor the region has changed for site$settle_ms (250 ms) and the play is off, at a lower priority than every
    # panel: so a held key, a play and a burst of strokes draw nothing, and their last state is drawn once. The palette,
    # the play stopping and the Dashboard showing again bring the drawer too. With the whole domain the settling is not
    # even watched: `moving` is NULL and reads no month.
    region_kinds <- REGION_PANEL_KINDS[c(has("bands"), has("dist"), has("samples") && !is.null(product$samples))]
    frames <- region_frames(dash_view, store, region_kinds)
    if (has("bands")) mod_image_server("bands", product, shown, "hist", root, frames = if ("bands" %in% names(region_kinds)) frames)
    if (has("dist")) mod_image_server("dist", current, shown, "dist", root, frames = if ("dist" %in% names(region_kinds)) frames)
    if (has("samples")) mod_image_server("samples", product, shown, "samples", root, frames = if ("samples" %in% names(region_kinds)) frames)
    if (length(region_kinds)) {
      moving <- shiny::reactive({ v <- dash_view(); if (is.null(v)) NULL else list(month = shown$yrmo(), view = v) })   # what the panels show of a region
      # the same once it has stood still for site$settle_ms: one timer at a time looks twice in that time, and two looks in a
      # row that find no change settle it (so 250 ms after one step, and at most half as much again after the last of
      # many). shiny::debounce() is not used: while its input keeps changing, as in a play, every change leaves one more
      # timer running, and a long play slows the server down (measured, 29 Nov 2026).
      settle_ms <- if (is.null(site$settle_ms)) 250 else site$settle_ms
      calm <- shiny::reactiveVal(NULL)
      changes <- 0L; seen <- 0L; quiet <- 0L; armed <- FALSE; look <- shiny::reactiveVal(0L)
      shiny::observe({
        s <- moving(); changes <<- changes + 1L
        if (is.null(s)) { shiny::isolate(calm(NULL)); return() }                # the whole domain: nothing to wait for, and no timer
        if (!armed) { armed <<- TRUE; seen <<- changes; quiet <<- -1L; shiny::isolate(look(look() + 1L)) }
      })
      shiny::observe({
        look()
        if (!armed) return()
        s <- shiny::isolate(moving())
        if (is.null(s)) { armed <<- FALSE; return() }
        if (changes == seen) quiet <<- quiet + 1L else { seen <<- changes; quiet <<- 0L }
        if (quiet >= 2L) { armed <<- FALSE; calm(s) } else shiny::invalidateLater(settle_ms / 2)
      })
      shiny::observe({
        s <- calm(); p <- current()
        if (is.null(s)) return()
        if (!is.null(playing) && isTRUE(playing())) return()                    # the months run: nothing is drawn
        if (!identical(s, shiny::isolate(moving()))) return()                   # the month or the region still moves: its settling follows
        frames$draw(s$view, function(kind) if (kind %in% PALETTE_KINDS) p else product, s$month,
                    function(module, msg) send_panel(session, "portal-img", c(list(id = session$ns(paste0(module, "-img"))), msg)))
      }, priority = -10)
    }
    # the region's series (step 4): the one picture drawn once per region and metric
    if (has("series")) mod_series_server("series", product, shown, root, jump, view = dash_view, store = store)
    # the preload window around the month shown, at most once a second
    vm <- product$viewer_months; n <- length(vm); kinds <- cache_kinds(product)
    # the URLs of months in the palette shown: the palette kinds from its folder, the others from the default's
    urls_of <- function(p, months) unlist(lapply(kinds, function(k) cache_url(if (k %in% PALETTE_KINDS) p else product, k, months)), use.names = FALSE)
    settled <- shiny::throttle(month$yrmo, 1000)
    shiny::observeEvent(list(settled(), current()$key), {
      i <- match(settled(), vm)
      if (is.na(i)) return()
      around <- setdiff(seq(max(1L, i - 6L), min(n, i + 24L)), i)
      session$sendCustomMessage("preload", list(urls = urls_of(current(), vm[around])))
    })
    if (isTRUE(site$preload_all)) shiny::observeEvent(current()$key, session$sendCustomMessage("preload_all", list(urls = urls_of(current(), vm))))
  })
}
