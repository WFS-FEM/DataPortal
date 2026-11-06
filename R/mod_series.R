# The record series (panel B): the once-rendered series_<metric>.png with a CSS month line laid over it
# at the month shown, positioned from the geometry the pre-render wrote (series_geometry.json: the
# normalized device coordinates of the first and last months' centers and of the plot region). The
# plot is also a slider: a click or a drag on it (www/series.js) picks the month under the pointer
# and the month control jumps there. The metric select lives in the sidebar (mod_series_controls_ui).
mod_series_controls_ui <- function(id, product) {
  ns <- shiny::NS(id)
  metrics <- product$style$series$metrics
  choices <- stats::setNames(names(metrics), vapply(names(metrics), function(m) metrics[[m]]$label, character(1)))
  shiny::selectInput(ns("metric"), "Time series", choices = choices, selected = product$style$series$default, width = "100%")
}

mod_series_ui <- function(id) shiny::uiOutput(shiny::NS(id, "plot"), class = "panel")

#' @param root the folder the cache lives under.
#' @param jump a reactiveVal the month control observes: set to the month picked on the plot, or NULL.
mod_series_server <- function(id, product, month, root = ".", jump = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    geom <- read_series_geometry(product, root)
    vm <- product$viewer_months
    output$plot <- shiny::renderUI({
      metric <- if (is.null(input$metric)) product$style$series$default else input$metric
      g <- geom[[metric]]
      if (is.null(g)) return(htmltools::div(class = "panel-missing", "no series"))
      i <- match(month$yrmo(), vm)
      line <- if (is.na(i)) NULL else {
        left <- 100 * (g$x0 + (i - 1) / max(1, g$n - 1) * (g$x1 - g$x0))
        htmltools::div(class = "month-line", style = sprintf("left:%.3f%%; top:%.3f%%; height:%.3f%%;", left, 100 * (1 - g$y1), 100 * (g$y1 - g$y0)))
      }
      htmltools::div(class = "series-wrap", `data-x0` = g$x0, `data-x1` = g$x1, `data-n` = g$n, `data-input` = session$ns("pick"),
        htmltools::tags$img(src = series_url(product, metric), class = "series-img", alt = product$style$series$metrics[[metric]]$label,
                            draggable = "false", title = if (is.na(i)) NULL else sprintf("the red line marks %s; click or drag to pick a month", month_short(month$yrmo()))),
        line)
    })
    if (!is.null(jump)) shiny::observeEvent(input$pick, {
      i <- suppressWarnings(as.integer(input$pick))
      if (!is.na(i) && i >= 1 && i <= length(vm)) jump(vm[i])
    })
  })
}
