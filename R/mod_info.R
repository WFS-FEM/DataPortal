# The key-information box: the lines of product$info(row, product) for the month shown, one per
# line, the label before the first colon set in bold. Text, no graphics.
mod_info_ui <- function(id) shiny::uiOutput(shiny::NS(id, "box"), class = "dash-info")

mod_info_server <- function(id, product, month) {
  shiny::moduleServer(id, function(input, output, session) {
    output$box <- shiny::renderUI({
      row <- product$summary[product$summary$yrmo == month$yrmo(), ]
      if (nrow(row) != 1) return(htmltools::div(class = "info-line", "no month"))
      lines <- product$info(row, product)
      htmltools::tagList(lapply(lines, function(l) {
        at <- regexpr(": ", l, fixed = TRUE)
        if (at > 0) htmltools::div(class = "info-line", htmltools::span(class = "info-key", substr(l, 1, at)), substr(l, at + 2, nchar(l)))
        else htmltools::div(class = "info-line", l)
      }))
    })
  })
}
