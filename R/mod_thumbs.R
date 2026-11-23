# The neighboring months: four thumbnails, two months back and two ahead, in a 2 x 2 grid with their
# slot as caption ("2 mo. prior" ... "2 mo. forward") and the month as the image's tooltip; the
# placeholder thumbnail beyond the ends of the product's months. The four <img> are built once and
# their sources swapped by "portal-img" messages (www/panels.js). A click asks the month control to
# jump to that month (the shared `jump` value).
THUMB_SLOTS <- c(-2L, -1L, 1L, 2L)

mod_thumbs_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(class = "dash-thumbs", htmltools::div(class = "thumb-grid", lapply(seq_along(THUMB_SLOTS), function(j) {
    k <- THUMB_SLOTS[j]
    htmltools::div(class = "thumb thumb-none",
      onclick = sprintf("var y = this.querySelector('img').dataset.yrmo; if (y) Shiny.setInputValue('%s', y, {priority: 'event'});", ns("click")),
      htmltools::div(class = "thumb-caption", sprintf("%d mo. %s", abs(k), if (k < 0) "prior" else "forward")),
      htmltools::tags$img(id = ns(paste0("t", j)), class = "thumb-img", src = BLANK_IMG, alt = "", draggable = "false"))
  })))
}

#' The four messages that show the neighbors of month m: source, title, the month (for the click) and whether the slot is empty.
thumb_messages <- function(product, m, ns, root = ".") {
  vm <- product$viewer_months
  i <- match(m, vm)
  lapply(seq_along(THUMB_SLOTS), function(j) {
    k <- THUMB_SLOTS[j]
    mj <- if (!is.na(i) && i + k >= 1 && i + k <= length(vm)) vm[i + k] else NA_character_
    if (!is.na(mj)) cache_month_files(product, mj, kinds = "thumb", root = root)
    list(id = ns(paste0("t", j)), src = cache_url(product, "thumb", if (is.na(mj)) "none" else mj),
         title = if (is.na(mj)) "none" else month_name(mj), alt = if (is.na(mj)) "none" else month_name(mj),
         yrmo = if (is.na(mj)) "" else mj, none = is.na(mj))
  })
}

#' @param jump a reactiveVal the month control observes, or NULL.
#' @param root the folder the cache lives under.
mod_thumbs_server <- function(id, product, month, jump = NULL, root = ".") {
  pr <- product_fn(product)   # the product, or a reactive that returns the palette variant shown
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observeEvent(list(month$yrmo(), pr()$key), for (msg in thumb_messages(pr(), month$yrmo(), session$ns, root)) send_panel(session, "portal-img", msg))
    if (!is.null(jump)) shiny::observeEvent(input$click, jump(input$click))
  })
}
