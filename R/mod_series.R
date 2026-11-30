# The record series (panel B): the once-rendered series_<metric>.png with a CSS month line laid over it
# at the month shown, positioned from the geometry the pre-render wrote (series_geometry.json: the
# normalized device coordinates of the first and last months' centers and of the plot region). The
# image and the line are built once and updated by "portal-series" messages (www/panels.js): a metric
# change swaps the image, a month change moves the line. The plot is also a slider: a click or a drag
# on it (www/series.js) picks the month under the pointer and the month control jumps there; a hover
# (www/hover.js) names the month and its value from the tips sent with the metric. The metric select
# lives in the sidebar (mod_series_controls_ui). With a region chosen (issue #19, step 4) the picture
# is the region's series, drawn once per region and metric (region_series(), R/region_view.R), and
# the same message carries its address, its geometry and its tips; the browser's side does not change.
mod_series_controls_ui <- function(id, product) {
  ns <- shiny::NS(id)
  metrics <- product$style$series$metrics
  # the control names a metric by its short name ("Total exposure"), which holds for the whole domain and for a region
  # alike (Holden, 29 Nov 2026); the picture's title says which it shows
  choices <- stats::setNames(names(metrics), vapply(names(metrics), function(m) series_metric_name(product, m), character(1)))
  shiny::selectInput(ns("metric"), "Time series", choices = choices, selected = product$style$series$default, width = "100%")
}

#' The short name of a series metric: its label in the style up to the first comma, which leaves out
#' what the label says of the whole domain ("Total exposure, summed over the Gulf domain" gives
#' "Total exposure"). The sidebar's control and the title of a region's series use it; the title
#' of the whole domain's series is the whole label. The style file itself does not change.
series_metric_name <- function(product, metric) sub(",.*$", "", product$style$series$metrics[[metric]]$label)

mod_series_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(id = ns("wrap"), class = "series-wrap", `data-input` = ns("pick"),
    htmltools::tags$img(class = "series-img", src = BLANK_IMG, alt = "", draggable = "false"),
    htmltools::div(class = "month-line", style = "display:none;"))
}

#' The hover tip of every viewer month for a metric (www/hover.js): "2005-08 | 86,800,000 cells/L".
#' The product's total (the exposure) is rounded to three significant figures in the product's units,
#' as the map's count box prints it; any other metric to the integer, in the units of its axis label.
#' @param x the metric over the viewer months: the summary's column, or a region's (issue #19, step 4).
series_tips <- function(product, metric, x = product$summary[[metric]][match(product$viewer_months, product$summary$yrmo)]) {
  vm <- product$viewer_months
  m <- product$style$series$metrics[[metric]]
  val <- if (identical(metric, product$total_column)) paste(vapply(x, function(v) fmt_n(signif(v, 3)), character(1)), product$units)
         else paste(vapply(x, function(v) fmt_n(round(v)), character(1)), if (is.null(m$ylab)) "" else m$ylab)
  sprintf("%s | %s", month_label(vm), trimws(val))
}

#' The message that shows a metric's series with the line at month m: the image, the geometry for the
#' slider (x0, x1, n), the line's position in percent (absent when the month is not in the series) and,
#' with tips = TRUE, the hover tips of the metric (sent when the metric changes, not with every month).
#' @param region the series of a region (region_series(), R/region_view.R; issue #19, step 4): its
#'   picture, geometry, title and values take the place of the cache's; NULL for the whole domain.
series_message <- function(product, geom, metric, m, id, tips = FALSE, region = NULL) {
  g <- if (is.null(region)) geom[[metric]] else region$geom
  if (is.null(g)) return(list(id = id, src = BLANK_IMG, alt = "no series", title = "no series"))
  i <- match(m, product$viewer_months)
  msg <- list(id = id, src = if (is.null(region)) series_url(product, metric) else region$src,
              alt = sprintf("%s; click or drag to pick a month", if (is.null(region)) product$style$series$metrics[[metric]]$label else region$title),
              title = "", x0 = g$x0, x1 = g$x1, n = g$n)
  if (!is.na(i)) msg <- c(msg, list(left = 100 * (g$x0 + (i - 1) / max(1, g$n - 1) * (g$x1 - g$x0)), top = 100 * (1 - g$y1), height = 100 * (g$y1 - g$y0)))
  if (tips) msg$tips <- I(if (is.null(region)) series_tips(product, metric) else series_tips(product, metric, region$values))
  msg
}

#' @param root the folder the cache lives under.
#' @param jump a reactiveVal the month control observes: set to the month picked on the plot, or NULL.
#' @param view a reactive that gives the view of the region the Dashboard shows (R/region_view.R), NULL
#'   for the whole domain; or NULL, a module without regions. With a view the series is the region's
#'   (issue #19, step 4): its picture is drawn once per region and metric into `store` and shown by
#'   the message of the whole domain's series, with the region's geometry and hover tips.
#' @param store the session's store of the pictures drawn for a region (region_store()).
mod_series_server <- function(id, product, month, root = ".", jump = NULL, view = NULL, store = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    geom <- read_series_geometry(product, root)
    vm <- product$viewer_months
    tips_sent <- NULL   # what the tips the browser holds are of: the metric and, for a region, its picture
    told <- NULL        # the last message, without its tips: a region changing elsewhere to no effect sends nothing again
    shiny::observe({
      metric <- if (is.null(input$metric)) product$style$series$default else input$metric
      r <- if (is.null(view)) NULL else region_series(product, view(), metric, store)
      of <- c(metric, r$src)
      msg <- series_message(product, geom, metric, month$yrmo(), session$ns("wrap"), tips = !identical(of, tips_sent), region = r)
      if (is.null(msg$tips) && identical(msg, told)) return()
      told <<- msg[names(msg) != "tips"]; tips_sent <<- of
      send_panel(session, "portal-series", msg)
    })
    if (!is.null(jump)) shiny::observeEvent(input$pick, {
      i <- suppressWarnings(as.integer(input$pick))
      if (!is.na(i) && i >= 1 && i <= length(vm)) jump(vm[i])
    })
  })
}
