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
    htmltools::div(class = "dash-map", if (has("map")) mod_map_ui(ns("map"))),
    htmltools::div(class = "dash-side",
      if (has("info")) mod_info_ui(ns("info")),
      if (has("thumbs")) mod_thumbs_ui(ns("thumbs")),
      if (has("notes")) mod_notes_ui(ns("notes"))),
    htmltools::div(class = "dash-hist", if (has("bands")) mod_image_ui(ns("bands"), "hist")),
    htmltools::div(class = "dash-dist", if (has("dist")) mod_image_ui(ns("dist"), "dist")),
    htmltools::div(class = "dash-samples", if (has("samples")) mod_image_ui(ns("samples"), "samples")),
    htmltools::div(class = "dash-series", if (has("series")) mod_series_ui(ns("series"))))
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
mod_product_server <- function(id, product, month, site, jump = NULL, root = ".", nav = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    has <- function(panel) panel %in% product$panels
    shown <- list(yrmo = shiny::throttle(month$yrmo, 100), index = month$index)   # the panels' pace
    # the palette variant shown: the map, the thumbnails and the value histogram follow it; the other panels do not change with the palette
    current <- shiny::reactive(with_palette(product, palette_shown(product, input)))
    # the dialog opens on the month the control shows, not the throttled one, and on the palette shown
    mod_export_server("export", product, month, site, root, palette = shiny::reactive(current()$palette_name))
    # the app's region (issue #19): chosen in the sidebar, the same for every page; the Data page downloads it
    region <- mod_region_server("region", product)
    # the Data page (issue #3): its map at the panels' pace, in the palette shown, while the page shows
    mod_data_server("data", product, shown, site, root, active = if (is.null(nav)) function() FALSE else shiny::reactive(identical(nav(), data_nav_value(product))), current = current, region = region)
    if (has("map")) mod_map_server("map", current, shown, root)
    if (has("info")) mod_info_server("info", product, shown)
    if (has("notes")) mod_notes_server("notes", product, shown)
    if (has("thumbs")) mod_thumbs_server("thumbs", current, shown, jump, root)
    if (has("bands")) mod_image_server("bands", product, shown, "hist", root)
    if (has("dist")) mod_image_server("dist", current, shown, "dist", root)
    if (has("samples")) mod_image_server("samples", product, shown, "samples", root)
    if (has("series")) mod_series_server("series", product, shown, root, jump)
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
