# The month control (the sidebar): the month's name, a slider over the viewer months with year marks
# under it, five buttons (a year back, a month back, play / pause, a month forward, a year forward),
# the play speed, a jump to a year, and the keyboard (www/keys.js: left and right arrows step a
# month, down and up arrows a year, Home and End jump, Space plays and pauses; the hint that names
# the keys is mod_month_help_ui, at the foot of the sidebar). The slider is built
# by renderUI so that the play speed is a user setting: it is rebuilt at the current month when the
# speed changes. Play is Shiny's own slider animation: its button is kept off screen and pressed by
# the play button and by Space (keys.js), which mirror its state. Returns list(yrmo = reactive,
# index = reactive); the index is the control's own, the yrmo is what every panel follows.
#' @param months the months offered (a character vector of yrmo, ascending): the viewer months of a product or their union.
#' @param site   the preset (speeds_ms, play_interval_ms).
#' @param above_speed tags placed between the buttons and the play speed (the products' palette toggle; Holden, 24 Nov 2026), or NULL.
mod_month_ui <- function(id, months, site, above_speed = NULL) {
  ns <- shiny::NS(id)
  speeds <- site$speeds_ms
  names(speeds) <- c("slow", "normal", "fast")[seq_along(speeds)]
  years <- unique(substr(months, 1, 4))
  step <- function(id, icon, caption, title)
    shiny::actionButton(ns(id), htmltools::tagList(shiny::icon(icon), htmltools::span(class = "btn-caption", caption)), class = "month-step", title = title)
  htmltools::tagList(
    htmltools::div(class = "month-label", shiny::textOutput(ns("label"), inline = TRUE)),
    shiny::uiOutput(ns("slider")),
    htmltools::div(class = "month-buttons",
      step("yearprev", "backward-fast", "1 year", "a year back (down arrow)"),
      step("prev", "backward-step", "1 month", "a month back (left arrow)"),
      htmltools::tags$button(type = "button", class = "btn btn-primary month-play", title = "play / pause (Space)",
                             shiny::icon("play"), htmltools::span(class = "btn-caption", "play")),
      step("next", "forward-step", "1 month", "a month forward (right arrow)"),
      step("yearnext", "forward-fast", "1 year", "a year forward (up arrow)")),
    above_speed,
    shiny::selectInput(ns("speed"), "Play speed", choices = speeds, selected = site$play_interval_ms, width = "100%"),
    shiny::selectInput(ns("year"), "Jump to year", choices = years, selected = substr(months[length(months)], 1, 4), width = "100%")
  )
}

#' The keyboard hint of the month control, for the foot of the sidebar (under the products' controls).
mod_month_help_ui <- function()
  htmltools::div(class = "month-help", "Keys: left and right arrows step a month, down and up arrows a year, Home and End jump to the ends, Space plays and pauses.")

#' The year marks under the slider: every fifth year (every year when the record is short), placed at
#' the January of the year along the slider's range and written with the last two digits ('85 for
#' 1985; the full year is the mark's tooltip).
slider_year_marks <- function(months) {
  n <- length(months)
  years <- unique(substr(months, 1, 4))
  every <- if (length(years) > 12) 5 else 1
  years <- years[as.integer(years) %% every == 0]
  htmltools::div(class = "slider-years", lapply(years, function(y) {
    i <- match(TRUE, substr(months, 1, 4) == y)
    htmltools::span(class = "slider-year", style = sprintf("left:%.3f%%;", if (n > 1) 100 * (i - 1) / (n - 1) else 0), title = y, paste0("'", substr(y, 3, 4)))
  }))
}

#' @param keys a reactive of the key presses (list(key, t)) from www/keys.js, or NULL.
#' @param jump a reactiveVal another module sets to a yrmo to jump to, or NULL.
mod_month_server <- function(id, months, site, keys = NULL, jump = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    n <- length(months)
    idx <- shiny::reactiveVal(n)   # the control opens on the last month offered
    # The values this module sends to its own slider and year select, waiting to come back. The browser
    # echoes every update as an input change, and an echo must not pass for a user action: in a burst of
    # key presses or picks the echoes of earlier values arrive after later moves and would replay them,
    # and an old year's echo would jump the month back to that year's January. Echoes come back in the
    # order sent, so an incoming value found in the queue clears it and everything before it.
    sent <- list(idx = integer(0), year = character(0))
    expose <- function() if (is.environment(session$userData)) session$userData$month_sent <- sent
    note_sent <- function(what, v) { sent[[what]] <<- c(sent[[what]], v); expose() }
    is_echo <- function(what, v) {
      k <- match(v, sent[[what]])
      if (is.na(k)) return(FALSE)
      sent[[what]] <<- sent[[what]][-seq_len(k)]; expose()
      TRUE
    }
    output$slider <- shiny::renderUI({
      speed <- as.integer(if (is.null(input$speed)) site$play_interval_ms else input$speed)
      cur <- shiny::isolate(idx())
      htmltools::tagList(
        shiny::sliderInput(session$ns("idx"), NULL, min = 1, max = n, value = cur, step = 1, ticks = FALSE, width = "100%",
                           animate = shiny::animationOptions(interval = speed, loop = TRUE)),
        slider_year_marks(months))
    })
    go <- function(i) {
      i <- max(1L, min(n, as.integer(i)))
      if (i != idx()) { idx(i); note_sent("idx", i); shiny::updateSliderInput(session, "idx", value = i) }
    }
    shiny::observeEvent(input$idx, {
      v <- as.integer(input$idx)
      if (is_echo("idx", v)) return()
      if (v != idx()) idx(v)
    })
    shiny::observeEvent(input$yearprev, go(idx() - 12L))
    shiny::observeEvent(input$prev, go(idx() - 1L))
    shiny::observeEvent(input[["next"]], go(idx() + 1L))
    shiny::observeEvent(input$yearnext, go(idx() + 12L))
    shiny::observeEvent(input$year, {
      y <- input$year
      if (is_echo("year", y)) return()
      if (!identical(y, substr(months[idx()], 1, 4))) go(match(TRUE, substr(months, 1, 4) == y))
    }, ignoreInit = TRUE)
    year_shown <- substr(months[n], 1, 4)   # what the year select shows; updated only when the month's year changes
    shiny::observe({
      y <- substr(months[idx()], 1, 4)
      if (!identical(y, year_shown)) { year_shown <<- y; note_sent("year", y); shiny::updateSelectInput(session, "year", selected = y) }
    })
    if (!is.null(keys)) shiny::observeEvent(keys(), {
      k <- keys()$key
      if (identical(k, "ArrowLeft")) go(idx() - 1L) else if (identical(k, "ArrowRight")) go(idx() + 1L)
      else if (identical(k, "ArrowDown")) go(idx() - 12L) else if (identical(k, "ArrowUp")) go(idx() + 12L)
      else if (identical(k, "Home")) go(1L) else if (identical(k, "End")) go(n)
    })
    if (!is.null(jump)) shiny::observeEvent(jump(), { i <- match(jump(), months); if (!is.na(i)) go(i) })
    output$label <- shiny::renderText(month_name(months[idx()]))
    list(yrmo = shiny::reactive(months[idx()]), index = shiny::reactive(idx()))
  })
}
