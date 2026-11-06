# An image panel: the pre-rendered PNG of one kind for the month shown (no R graphics per month).
# mod_map is the main map; the class histogram, the value histogram and the samples panel are the
# same module with another kind. A month the product does not offer shows a placeholder; a missing
# PNG is rendered on first use (cache_month_files, the lazy path).
mod_image_ui <- function(id) shiny::uiOutput(shiny::NS(id, "img"), class = "panel")

#' @param kind the cache kind: "main", "hist", "dist" or "samples".
#' @param root the folder the cache lives under (the app directory; a temp folder in the tests).
mod_image_server <- function(id, product, month, kind, root = ".") {
  shiny::moduleServer(id, function(input, output, session) {
    output$img <- shiny::renderUI({
      m <- month$yrmo()
      if (!(m %in% product$viewer_months)) return(htmltools::div(class = paste("panel-missing", paste0("panel-", kind)), "no month"))
      cache_month_files(product, m, kinds = kind, root = root)
      htmltools::tags$img(src = cache_url(product, kind, m), class = paste("panel-img", paste0("panel-", kind)), alt = sprintf("%s, %s", kind, month_name(m)))
    })
  })
}

mod_map_ui <- function(id) mod_image_ui(id)
mod_map_server <- function(id, product, month, root = ".") mod_image_server(id, product, month, "main", root)
