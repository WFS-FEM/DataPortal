# A range of months as four selects: a month and a year for the first month, a month and a year for
# the last. The Export dialog (R/mod_export.R, issue #2) and the Data page (R/mod_data.R, issue #3)
# build their From and To with these functions and read them back with month_range_of(). The tags
# are the ones the Export dialog has had since issue #2; nothing here holds state.

#' One end of a range of months: a label, then a month select and a year select with the ids
#' <id>_month and <id>_year.
#' @param ns    the namespace function of the module.
#' @param yrmo  the month the selects open on.
#' @param years the years offered, as text.
month_end_ui <- function(ns, label, id, yrmo, years) {
  months <- stats::setNames(sprintf("%02d", 1:12), month.abb)
  pick <- function(id, choices, selected) shiny::selectInput(ns(id), NULL, choices = choices, selected = selected, selectize = FALSE, width = "auto")
  htmltools::div(class = "export-end", htmltools::span(class = "export-end-label", label),
                 pick(paste0(id, "_month"), months, substr(yrmo, 5, 6)), pick(paste0(id, "_year"), years, substr(yrmo, 1, 4)))
}

#' The From and To of a range of months, side by side: the inputs from_month, from_year, to_month and to_year.
#' @param from,to the months the range opens on.
month_range_ui <- function(ns, from, to, years) {
  htmltools::div(class = "export-range", month_end_ui(ns, "From", "from", from, years), month_end_ui(ns, "To", "to", to, years))
}

#' The range the four selects describe: list(from, to) as yrmo, or NULL while one of them has not reported.
#' @param input a list of the inputs (from_month, from_year, to_month, to_year).
month_range_of <- function(input) {
  if (is.null(input$from_year) || is.null(input$from_month) || is.null(input$to_year) || is.null(input$to_month)) return(NULL)
  list(from = paste0(input$from_year, input$from_month), to = paste0(input$to_year, input$to_month))
}
