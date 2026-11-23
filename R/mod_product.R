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

#' The product's controls for the sidebar: the series metric, then the Export button (issue #2).
mod_product_sidebar_ui <- function(id, product) {
  htmltools::tagList(
    if ("series" %in% product$panels) mod_series_controls_ui(shiny::NS(id, "series"), product),
    mod_export_ui(shiny::NS(id, "export")))
}

#' @param root the app directory: the folder the cache lives under and the one that holds
#'   ATTRIBUTION.md for the exports (a temp folder in the tests).
mod_product_server <- function(id, product, month, site, jump = NULL, root = ".") {
  shiny::moduleServer(id, function(input, output, session) {
    has <- function(panel) panel %in% product$panels
    shown <- list(yrmo = shiny::throttle(month$yrmo, 100), index = month$index)   # the panels' pace
    mod_export_server("export", product, month, site, root)   # the dialog opens on the month the control shows, not the throttled one
    if (has("map")) mod_map_server("map", product, shown, root)
    if (has("info")) mod_info_server("info", product, shown)
    if (has("notes")) mod_notes_server("notes", product, shown)
    if (has("thumbs")) mod_thumbs_server("thumbs", product, shown, jump, root)
    if (has("bands")) mod_image_server("bands", product, shown, "hist", root)
    if (has("dist")) mod_image_server("dist", product, shown, "dist", root)
    if (has("samples")) mod_image_server("samples", product, shown, "samples", root)
    if (has("series")) mod_series_server("series", product, shown, root, jump)
    # the preload window around the month shown, at most once a second
    vm <- product$viewer_months; n <- length(vm); kinds <- cache_kinds(product)
    settled <- shiny::throttle(month$yrmo, 1000)
    shiny::observeEvent(settled(), {
      i <- match(settled(), vm)
      if (is.na(i)) return()
      around <- setdiff(seq(max(1L, i - 6L), min(n, i + 24L)), i)
      urls <- unlist(lapply(kinds, function(k) cache_url(product, k, vm[around])), use.names = FALSE)
      session$sendCustomMessage("preload", list(urls = urls))
    })
    if (isTRUE(site$preload_all)) {
      urls <- unlist(lapply(kinds, function(k) cache_url(product, k, vm)), use.names = FALSE)
      session$sendCustomMessage("preload_all", list(urls = urls))
    }
  })
}
