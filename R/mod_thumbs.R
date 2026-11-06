# The neighboring months: four thumbnails, two months back and two ahead, in a 2 x 2 grid with their
# slot as caption ("2 mo. prior" ... "2 mo. forward") and the month as the image's tooltip; the
# placeholder thumbnail beyond the ends of the product's months. A click asks the month control to
# jump to that month (the shared `jump` value).
mod_thumbs_ui <- function(id) shiny::uiOutput(shiny::NS(id, "grid"), class = "dash-thumbs")

#' @param jump a reactiveVal the month control observes, or NULL.
#' @param root the folder the cache lives under.
mod_thumbs_server <- function(id, product, month, jump = NULL, root = ".") {
  shiny::moduleServer(id, function(input, output, session) {
    vm <- product$viewer_months
    output$grid <- shiny::renderUI({
      i <- match(month$yrmo(), vm)
      slots <- lapply(c(-2L, -1L, 1L, 2L), function(k) {
        j <- i + k
        m <- if (!is.na(i) && j >= 1 && j <= length(vm)) vm[j] else NA_character_
        if (!is.na(m)) cache_month_files(product, m, kinds = "thumb", root = root)
        htmltools::div(class = if (is.na(m)) "thumb thumb-none" else "thumb",
          onclick = if (!is.na(m)) sprintf("Shiny.setInputValue('%s', '%s', {priority: 'event'})", session$ns("click"), m),
          htmltools::div(class = "thumb-caption", sprintf("%d mo. %s", abs(k), if (k < 0) "prior" else "forward")),
          htmltools::tags$img(src = cache_url(product, "thumb", if (is.na(m)) "none" else m), class = "thumb-img",
                              title = if (is.na(m)) "none" else month_name(m), alt = if (is.na(m)) "none" else month_name(m)))
      })
      htmltools::div(class = "thumb-grid", slots)
    })
    if (!is.null(jump)) shiny::observeEvent(input$click, jump(input$click))
  })
}
