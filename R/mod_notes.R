# The notes box: what the agency reports said about the month shown (the notes contract of
# R/notes_read.R; for red tide, FWC's weekly status reports with NOAA's bulletins as the second
# source). Every value is a quote or a parsed field of the dataset, every report a link that opens
# in a new tab; the same lines in every month so the box keeps its height. Text, no graphics.
mod_notes_ui <- function(id) shiny::uiOutput(shiny::NS(id, "box"), class = "dash-notes")

#' @param month the list(yrmo, index) of reactives the product module passes (the throttled pace).
#' @param show_regions the regions named in the box (the product's domain); the rest in one phrase.
mod_notes_server <- function(id, product, month, show_regions = c("sw", "nw")) {
  shiny::moduleServer(id, function(input, output, session) {
    output$box <- shiny::renderUI({
      notes <- product$notes
      if (is.null(notes)) return(htmltools::div(class = "notes-line", "no notes"))
      lines <- notes_lines(notes, month$yrmo(), show_regions)
      htmltools::tagList(
        htmltools::div(class = "notes-title", notes$meta$title_short %||% "Agency reports"),
        lapply(lines, notes_line_tag))
    })
  })
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' One line of the box: the key in bold, the value, then the links (date texts) separated by commas.
notes_line_tag <- function(l) {
  links <- NULL
  if (!is.null(l$links) && nrow(l$links)) {
    as <- lapply(seq_len(nrow(l$links)), function(i)
      htmltools::tags$a(href = l$links$href[i], target = "_blank", rel = "noopener", title = l$links$title[i], l$links$text[i]))
    sep <- rep(list(", "), length(as)); sep[[length(sep)]] <- NULL
    links <- htmltools::span(class = "notes-links", " ", do.call(htmltools::tagList, c(rbind(as, c(sep, list(NULL)))[seq_len(2 * length(as) - 1)])))
  }
  htmltools::div(class = "notes-line", htmltools::span(class = "info-key", paste0(l$key, ": ")), htmltools::span(class = "notes-value", l$value), links)
}
