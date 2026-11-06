# The month control (the sidebar): the month's name, a slider over the viewer months with Shiny's own
# play button, first / previous / next / last, the play speed, a jump to a year, and the keyboard
# (www/keys.js: ArrowLeft, ArrowRight, Home, End; Space presses the play button). The slider is built
# by renderUI so that the play speed is a user setting: it is rebuilt at the current month when the
# speed changes. Returns list(yrmo = reactive, index = reactive); the index is the control's own, the
# yrmo is what every panel follows.
#' @param months the months offered (a character vector of yrmo, ascending): the viewer months of a product or their union.
#' @param site   the preset (speeds_ms, play_interval_ms).
mod_month_ui <- function(id, months, site) {
  ns <- shiny::NS(id)
  speeds <- site$speeds_ms
  names(speeds) <- c("slow", "normal", "fast")[seq_along(speeds)]
  years <- unique(substr(months, 1, 4))
  htmltools::tagList(
    htmltools::div(class = "month-label", shiny::textOutput(ns("label"), inline = TRUE)),
    shiny::uiOutput(ns("slider")),
    htmltools::div(class = "month-buttons",
      shiny::actionButton(ns("first"), NULL, icon = shiny::icon("backward-fast"), title = "first month (Home)"),
      shiny::actionButton(ns("prev"), NULL, icon = shiny::icon("backward-step"), title = "previous month (left arrow)"),
      shiny::actionButton(ns("next"), NULL, icon = shiny::icon("forward-step"), title = "next month (right arrow)"),
      shiny::actionButton(ns("last"), NULL, icon = shiny::icon("forward-fast"), title = "last month (End)")),
    shiny::selectInput(ns("speed"), "Play speed", choices = speeds, selected = site$play_interval_ms, width = "100%"),
    shiny::selectInput(ns("year"), "Jump to year", choices = years, selected = substr(months[length(months)], 1, 4), width = "100%"),
    htmltools::div(class = "month-help", "Keys: left and right arrows step, Home and End jump, Space plays and pauses.")
  )
}

#' @param keys a reactive of the key presses (list(key, t)) from www/keys.js, or NULL.
#' @param jump a reactiveVal another module sets to a yrmo to jump to, or NULL.
mod_month_server <- function(id, months, site, keys = NULL, jump = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    n <- length(months)
    idx <- shiny::reactiveVal(n)   # the control opens on the last month offered
    output$slider <- shiny::renderUI({
      speed <- as.integer(if (is.null(input$speed)) site$play_interval_ms else input$speed)
      cur <- shiny::isolate(idx())
      shiny::sliderInput(session$ns("idx"), NULL, min = 1, max = n, value = cur, step = 1, ticks = FALSE, width = "100%",
                         animate = shiny::animationOptions(interval = speed, loop = TRUE))
    })
    go <- function(i) {
      i <- max(1L, min(n, as.integer(i)))
      if (i != idx()) { idx(i); shiny::updateSliderInput(session, "idx", value = i) }
    }
    shiny::observeEvent(input$idx, { if (as.integer(input$idx) != idx()) idx(as.integer(input$idx)) })
    shiny::observeEvent(input$first, go(1L))
    shiny::observeEvent(input$prev, go(idx() - 1L))
    shiny::observeEvent(input[["next"]], go(idx() + 1L))
    shiny::observeEvent(input$last, go(n))
    shiny::observeEvent(input$year, {
      if (!identical(input$year, substr(months[idx()], 1, 4))) go(match(TRUE, substr(months, 1, 4) == input$year))
    }, ignoreInit = TRUE)
    shiny::observe(shiny::updateSelectInput(session, "year", selected = substr(months[idx()], 1, 4)))
    if (!is.null(keys)) shiny::observeEvent(keys(), {
      k <- keys()$key
      if (identical(k, "ArrowLeft")) go(idx() - 1L) else if (identical(k, "ArrowRight")) go(idx() + 1L)
      else if (identical(k, "Home")) go(1L) else if (identical(k, "End")) go(n)
    })
    if (!is.null(jump)) shiny::observeEvent(jump(), { i <- match(jump(), months); if (!is.na(i)) go(i) })
    output$label <- shiny::renderText(month_name(months[idx()]))
    list(yrmo = shiny::reactive(months[idx()]), index = shiny::reactive(idx()))
  })
}
