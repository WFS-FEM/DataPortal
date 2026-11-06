# The record series (panel B): the once-rendered series_<metric>.png with a CSS month line laid over it
# at the month shown, positioned from the geometry the pre-render wrote (series_geometry.json: the
# normalized device coordinates of the first and last months' centers and of the plot region). The
# image and the line are built once and updated by "portal-series" messages (www/panels.js): a metric
# change swaps the image, a month change moves the line. The plot is also a slider: a click or a drag
# on it (www/series.js) picks the month under the pointer and the month control jumps there. The
# metric select lives in the sidebar (mod_series_controls_ui).
mod_series_controls_ui <- function(id, product) {
  ns <- shiny::NS(id)
  metrics <- product$style$series$metrics
  choices <- stats::setNames(names(metrics), vapply(names(metrics), function(m) metrics[[m]]$label, character(1)))
  shiny::selectInput(ns("metric"), "Time series", choices = choices, selected = product$style$series$default, width = "100%")
}

mod_series_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(id = ns("wrap"), class = "series-wrap", `data-input` = ns("pick"),
    htmltools::tags$img(class = "series-img", src = BLANK_IMG, alt = "", draggable = "false"),
    htmltools::div(class = "month-line", style = "display:none;"))
}

#' The message that shows a metric's series with the line at month m: the image, the geometry for the
#' slider (x0, x1, n) and the line's position in percent (absent when the month is not in the series).
series_message <- function(product, geom, metric, m, id) {
  g <- geom[[metric]]
  if (is.null(g)) return(list(id = id, src = BLANK_IMG, alt = "no series", title = "no series"))
  i <- match(m, product$viewer_months)
  msg <- list(id = id, src = series_url(product, metric), alt = product$style$series$metrics[[metric]]$label, x0 = g$x0, x1 = g$x1, n = g$n,
              title = if (is.na(i)) "click or drag to pick a month" else sprintf("the red line marks %s; click or drag to pick a month", month_short(m)))
  if (!is.na(i)) msg <- c(msg, list(left = 100 * (g$x0 + (i - 1) / max(1, g$n - 1) * (g$x1 - g$x0)), top = 100 * (1 - g$y1), height = 100 * (g$y1 - g$y0)))
  msg
}

#' @param root the folder the cache lives under.
#' @param jump a reactiveVal the month control observes: set to the month picked on the plot, or NULL.
mod_series_server <- function(id, product, month, root = ".", jump = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    geom <- read_series_geometry(product, root)
    vm <- product$viewer_months
    shiny::observe({
      metric <- if (is.null(input$metric)) product$style$series$default else input$metric
      send_panel(session, "portal-series", series_message(product, geom, metric, month$yrmo(), session$ns("wrap")))
    })
    if (!is.null(jump)) shiny::observeEvent(input$pick, {
      i <- suppressWarnings(as.integer(input$pick))
      if (!is.na(i) && i >= 1 && i <= length(vm)) jump(vm[i])
    })
  })
}
