# The Export dialog (issue #2). One button in the sidebar, under the series select, opens a dialog
# preset to the month shown (E1). The dialog asks what to export (the map, the dashboard, the year
# pages and, where the gifski package is installed, the animation of issue #15), which months or
# years, for the images the format and the resolution, for the animation its speed and whether it
# ends with a frame of the data provenance (not unless asked), and, for a product with more than one palette, the map palette, preset to the one the screen shows; one line
# says what the download will hold, or why it cannot be made; one button downloads it. The request is
# export_spec() of the dialog's inputs (R/export.R), a pure reactive: nothing the server sends to an
# input drives state, so no echo can replay. The download is export_run() under a progress bar,
# inside the download itself (E6); the limits of a range come from the preset (export_limits(site)).
# Three facts of Shiny shape the code: the download button of a dialog built on the server needs the
# module's namespace; a download output is suspended while its button is not on the page, so it is
# told not to be; and a dialog stops only Escape, so www/keys.js ignores the keys while one is open
# (and pauses the play).

#' The Export button of the sidebar.
mod_export_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::div(class = "export-open",
    shiny::actionButton(ns("open"), "Export Maps", icon = shiny::icon("download"), class = "btn-outline-primary", width = "100%",
                        title = "save the map, the dashboard, the year pages or an animation as files"))
}

#' The dialog's tags, a pure function of the product and the month shown.
#' @param ns     the namespace function of the module (session$ns).
#' @param yrmo   the month shown when the dialog opens: what "the month shown" exports, and the year
#'               the range and the year pages are preset to.
#' @param limits export_limits(site): the months a range may hold.
#' @param what,span what the dialog opens on: "map", "dashboard", "pdf" or "gif"; "one" month or a "range".
#' @param palette the palette the dialog opens on, by name (the one the screen shows); the product's
#'               default when NULL or unknown. A product with one palette has no palette choice.
#' @param gif    offer the animation (export_gif_available(): the gifski package is installed).
#' @param note   a line for the head of the dialog, or NULL: with a region chosen in the sidebar, that the
#'               exported figures show the whole domain (issue #19, R12; export_region_note()).
export_dialog <- function(ns, product, yrmo, limits = export_limits(), what = "map", span = "one", palette = NULL, gif = export_gif_available(), note = NULL) {
  pals <- palette_names(product)
  if (is.null(palette) || !(palette %in% pals)) palette <- product$palette_default
  kinds <- c("The map" = "map", "The dashboard (one page: map, charts, reports)" = "dashboard", "Year pages (one PDF, twelve maps a page)" = "pdf",
             if (isTRUE(gif)) c("Animation (one GIF of the maps over a range of months)" = "gif"))
  if (!(what %in% kinds)) what <- "map"
  speeds <- sort(EXPORT_GIF_FPS)
  speed_names <- if (length(speeds) == 3) sprintf("%s (%s frames a second)", c("slow", "normal", "fast"), speeds) else sprintf("%s frames a second", speeds)
  vm <- product$viewer_months
  if (!(yrmo %in% vm)) yrmo <- vm[length(vm)]   # a shared month control can show a month this product lacks
  years <- unique(substr(vm, 1, 4))
  year <- substr(yrmo, 1, 4)
  in_year <- vm[substr(vm, 1, 4) == year]       # a range opens on the year of the month shown
  fmts <- export_formats()
  pick <- function(id, choices, selected) shiny::selectInput(ns(id), NULL, choices = choices, selected = selected, selectize = FALSE, width = "auto")
  mm <- limits$max_months
  shiny::modalDialog(
    title = sprintf("Export: %s", product$name), easyClose = TRUE, size = "m",
    if (!is.null(note)) htmltools::div(class = "export-hint export-region-note", note),
    shiny::radioButtons(ns("what"), "What", selected = what, width = "100%", choices = kinds),
    # the images: the month shown or a range; the animation: always a range, with the same From and To
    shiny::conditionalPanel("input.what == 'map' || input.what == 'dashboard'", ns = ns,
      shiny::radioButtons(ns("span"), "Months", selected = span, width = "100%",
                          choices = stats::setNames(c("one", "range"), c(sprintf("The month shown (%s)", month_name(yrmo)), "A range of months, as one zip")))),
    shiny::conditionalPanel("input.what == 'gif' || ((input.what == 'map' || input.what == 'dashboard') && input.span == 'range')", ns = ns,
      month_range_ui(ns, in_year[1], in_year[length(in_year)], years),   # the From and To selects (R/month_range.R), shared with the Data page
      shiny::conditionalPanel("input.what != 'gif'", ns = ns,
        htmltools::div(class = "export-hint", sprintf("One download holds at most %s maps or %s dashboards.", fmt_n(mm[["map"]]), fmt_n(mm[["dashboard"]])))),
      shiny::conditionalPanel("input.what == 'gif'", ns = ns,
        htmltools::div(class = "export-hint", "One frame a month, each with the exposure series; the animation may cover the whole record."))),
    shiny::conditionalPanel("input.what == 'map' || input.what == 'dashboard'", ns = ns,
      htmltools::div(class = "export-image",
        shiny::selectInput(ns("format"), "Format", choices = stats::setNames(unname(fmts), names(fmts)), selected = fmts[[1]], selectize = FALSE, width = "auto"),
        shiny::selectInput(ns("dpi"), "Resolution", choices = stats::setNames(EXPORT_DPI, sprintf("%s dpi", EXPORT_DPI)), selected = EXPORT_DPI[1], selectize = FALSE, width = "auto"))),
    if (isTRUE(gif)) shiny::conditionalPanel("input.what == 'gif'", ns = ns,
      htmltools::div(class = "export-image",
        shiny::selectInput(ns("fps"), "Speed", choices = stats::setNames(speeds, speed_names), selected = EXPORT_GIF_FPS[1], selectize = FALSE, width = "auto")),
      # the closing frame is the user's choice, off when the dialog opens: without it the animation starts again at once
      shiny::checkboxInput(ns("closing"), "Add a closing frame with the data provenance", value = FALSE, width = "100%")),   # a label that fits the dialog on one line
    shiny::conditionalPanel("input.what == 'pdf'", ns = ns,
      htmltools::div(class = "export-range",
        htmltools::div(class = "export-end", htmltools::span(class = "export-end-label", "From"), pick("year_from", years, year)),
        htmltools::div(class = "export-end", htmltools::span(class = "export-end-label", "To"), pick("year_to", years, year))),
      htmltools::div(class = "export-hint", sprintf("One page per year; the record runs from %s to %s.", years[1], years[length(years)]))),
    if (length(pals) > 1) shiny::radioButtons(ns("palette"), "Map palette", selected = palette, inline = TRUE, width = "100%",
                                              choices = stats::setNames(pals, vapply(pals, function(n) palette_label(product, n), character(1)))),
    shiny::uiOutput(ns("summary")),
    footer = htmltools::tagList(
      shiny::conditionalPanel("output.ok == 'yes'", ns = ns, class = "export-download", shiny::downloadButton(ns("download"), "Download", class = "btn-primary")),
      shiny::modalButton("Close"))
  )
}

#' The request the dialog's inputs describe, as an export_spec(); NULL while the dialog has not
#' reported its inputs.
#' @param input a list of the dialog's inputs (what, span, the range's ends, format, dpi, the years,
#'              the speed of the animation and its closing frame, and the palette where the product has more than one).
#' @param yrmo  the month shown when the dialog opened.
export_request <- function(product, input, yrmo, limits = export_limits()) {
  what <- input$what
  if (is.null(what)) return(NULL)
  palette <- NULL   # a product with one palette has no palette input, and a stale one is not read
  if (length(palette_names(product)) > 1) { palette <- input$palette; if (is.null(palette)) return(NULL) }
  if (identical(what, "pdf")) {
    if (is.null(input$year_from) || is.null(input$year_to)) return(NULL)
    return(export_spec(product, "pdf", from = input$year_from, to = input$year_to, palette = palette))
  }
  no_ends <- is.null(input$from_year) || is.null(input$from_month) || is.null(input$to_year) || is.null(input$to_month)
  if (identical(what, "gif")) {   # always a range, whatever the Months choice of the images says
    if (no_ends || is.null(input$fps)) return(NULL)
    return(export_spec(product, "gif", from = paste0(input$from_year, input$from_month), to = paste0(input$to_year, input$to_month), fps = input$fps,
                       closing = isTRUE(input$closing), palette = palette))
  }
  if (is.null(input$format) || is.null(input$dpi) || is.null(yrmo)) return(NULL)
  range <- identical(input$span, "range")
  if (range && no_ends) return(NULL)
  from <- if (range) paste0(input$from_year, input$from_month) else yrmo
  to <- if (range) paste0(input$to_year, input$to_month) else yrmo
  export_spec(product, what, format = input$format, from = from, to = to, dpi = input$dpi, limits = limits, palette = palette)
}

#' @param month the month control (list(yrmo = reactive, ...)).
#' @param site  the preset (export$max_months).
#' @param root  the portal root (ATTRIBUTION.md), the app directory.
#' @param palette a reactive that gives the name of the palette the screen shows (the dialog opens on
#'              it), or NULL: the dialog opens on the product's default palette.
#' The line the Export dialog opens with while a region is chosen in the sidebar: the figures it
#' exports are the whole domain's (a region's figures are parked for an issue of their own, D4),
#' and the region's numbers are a download of the Data Export page. NULL for the whole domain and
#' for a region that cannot be used.
#' @param rr the resolved region (region_resolve()), or NULL.
export_region_note <- function(rr) {
  if (is.null(rr) || !isTRUE(rr$ok) || identical(rr$region$type, "domain")) return(NULL)
  sprintf("These figures show the whole domain, not %s. The region's numbers are a download of the Data Export page.", region_label(rr))
}

#' @param region a function that gives the resolved region of the app when the dialog opens (R/mod_region.R),
#'   or NULL: the dialog then says that its figures show the whole domain (export_region_note()).
mod_export_server <- function(id, product, month, site = NULL, root = ".", palette = NULL, region = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    limits <- export_limits(site)
    opened <- shiny::reactiveVal(NULL)           # the month shown when the dialog opened
    opened_palette <- shiny::reactiveVal(NULL)   # and the palette it opened on
    open <- function(what = "map", span = "one") {
      m <- shiny::isolate(month$yrmo())
      if (!(m %in% product$viewer_months)) m <- product$viewer_months[length(product$viewer_months)]
      pal <- if (is.function(palette)) shiny::isolate(palette()) else product$palette_default
      opened(m); opened_palette(pal)
      note <- if (is.function(region)) export_region_note(shiny::isolate(region())) else NULL
      shiny::showModal(export_dialog(session$ns, product, m, limits, what = what, span = span, palette = pal, note = note))
    }
    shiny::observeEvent(input$open, open())
    # WFS_PORTAL_OPEN=export opens the dialog when a session starts (a check in a headless browser):
    # export, export:dashboard, export:pdf, export:gif, export:range
    hook <- strsplit(Sys.getenv("WFS_PORTAL_OPEN", ""), ":", fixed = TRUE)[[1]]
    if (length(hook) && identical(hook[1], "export")) {
      state <- if (length(hook) > 1) hook[2] else "map"
      shiny::observeEvent(TRUE, open(what = if (state %in% c("dashboard", "pdf", "gif")) state else "map", span = if (identical(state, "range")) "range" else "one"), once = TRUE)
    }
    spec <- shiny::reactive(export_request(product, shiny::reactiveValuesToList(input), opened(), limits))
    output$summary <- shiny::renderUI({
      s <- spec()
      if (is.null(s)) return(NULL)
      if (isTRUE(s$ok)) htmltools::div(class = "export-summary", s$label)
      else htmltools::div(class = "export-summary export-refused", s$message)
    })
    output$ok <- shiny::renderText(if (isTRUE(spec()$ok)) "yes" else "no")
    shiny::outputOptions(output, "ok", suspendWhenHidden = FALSE)   # no element shows it: the download button's panel reads it
    output$download <- shiny::downloadHandler(
      filename = function() spec()$name,
      content = function(file) {
        s <- spec()
        if (!isTRUE(s$ok)) stop("The export cannot be made", call. = FALSE)
        # the animation: its frames fill the first half of the bar, and the encoding, which reports nothing, follows the last frame
        step <- if (identical(s$what, "gif")) function(i, n) shiny::setProgress(i / (2 * n), detail = if (i < n) sprintf("frame %s of %s", fmt_n(i), fmt_n(n)) else "encoding the animation")
                else function(i, n) shiny::setProgress(i / n, detail = sprintf("%s of %s", fmt_n(i), fmt_n(n)))
        shiny::withProgress(message = "Preparing the export", value = 0, {
          tryCatch(
            export_run(product, s, file, root = root, progress = step),
            error = function(e) {   # the browser shows a failed download; the page says why
              shiny::showNotification(conditionMessage(e), type = "error", duration = NULL)
              stop(e)
            })
        })
      })
    shiny::outputOptions(output, "download", suspendWhenHidden = FALSE)   # the button lives in a dialog, off the page until opened
    invisible(list(spec = spec, opened = opened, palette = opened_palette))
  })
}
