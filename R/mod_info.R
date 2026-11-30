# The key-information box: the lines of product$info(row, product) for the month shown, one per
# line, the label before the first colon set in bold. Text, no graphics. With the view of a region
# (issue #19; R/region_view.R) the lines are the region's, product$info(row, product, view).
mod_info_ui <- function(id) shiny::uiOutput(shiny::NS(id, "box"), class = "dash-info")

#' @param view a reactive that gives the view of the region shown (region_view()), NULL for the
#'   whole domain; or NULL, a box that knows no region. The whole domain's lines are made by the
#'   call of before this issue.
mod_info_server <- function(id, product, month, view = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    regional <- !is.null(view) && length(formals(product$info)) >= 3   # a product whose lines know a region
    output$box <- shiny::renderUI({
      row <- product$summary[product$summary$yrmo == month$yrmo(), ]
      if (nrow(row) != 1) return(htmltools::div(class = "info-line", "no month"))
      v <- if (regional) view() else NULL
      lines <- if (is.null(v)) product$info(row, product) else product$info(row, product, v)
      htmltools::tagList(lapply(lines, function(l) {
        at <- regexpr(": ", l, fixed = TRUE)
        if (at > 0) htmltools::div(class = "info-line", htmltools::span(class = "info-key", substr(l, 1, at)), substr(l, at + 2, nchar(l)))
        else htmltools::div(class = "info-line", l)
      }))
    })
  })
}
