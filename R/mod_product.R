# One product's panels, composed from product$panels in the dashboard's arrangement: the map with the
# key information and the thumbnails to its right, the class histogram, the value histogram and the
# samples across the middle, the series across the bottom. Every panel follows month$yrmo(). After
# every month change the browser is told which images to preload (the next 24 and the previous 6
# months of every kind); with site$preload_all the whole record is queued once.
mod_product_ui <- function(id, product) {
  ns <- shiny::NS(id)
  has <- function(panel) panel %in% product$panels
  middle <- c(if (has("bands")) "bands", if (has("dist")) "dist", if (has("samples")) "samples")
  htmltools::div(class = "dash",
    htmltools::div(class = "dash-top",
      htmltools::div(class = "dash-map", if (has("map")) mod_map_ui(ns("map"))),
      htmltools::div(class = "dash-side",
        if (has("info")) mod_info_ui(ns("info")),
        if (has("thumbs")) mod_thumbs_ui(ns("thumbs")))),
    if (length(middle)) htmltools::div(class = "dash-middle", style = sprintf("grid-template-columns: repeat(%d, 1fr);", length(middle)),
                                       lapply(middle, function(k) mod_image_ui(ns(k)))),
    if (has("series")) htmltools::div(class = "dash-series", mod_series_ui(ns("series"))))
}

#' The product's controls for the sidebar (the series metric).
mod_product_sidebar_ui <- function(id, product) {
  if ("series" %in% product$panels) mod_series_controls_ui(shiny::NS(id, "series"), product)
}

#' @param root the folder the cache lives under (the app directory; a temp folder in the tests).
mod_product_server <- function(id, product, month, site, jump = NULL, root = ".") {
  shiny::moduleServer(id, function(input, output, session) {
    has <- function(panel) panel %in% product$panels
    if (has("map")) mod_map_server("map", product, month, root)
    if (has("info")) mod_info_server("info", product, month)
    if (has("thumbs")) mod_thumbs_server("thumbs", product, month, jump, root)
    if (has("bands")) mod_image_server("bands", product, month, "hist", root)
    if (has("dist")) mod_image_server("dist", product, month, "dist", root)
    if (has("samples")) mod_image_server("samples", product, month, "samples", root)
    if (has("series")) mod_series_server("series", product, month, root)
    # the preload window around the month shown
    vm <- product$viewer_months; n <- length(vm); kinds <- cache_kinds(product)
    shiny::observeEvent(month$yrmo(), {
      i <- match(month$yrmo(), vm)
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
