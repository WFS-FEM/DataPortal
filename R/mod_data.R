# The Data page (issue #3): the data behind the maps as a download. A page of the navbar beside the
# maps: on the left what to download (the tables and the maps as grids, as checkboxes), the months
# (From and To, and a button that sets them to the whole record), the region, one line that says
# what the download will hold or why it cannot be made, and the Download button; on the right the
# map of the month the sidebar shows and the series of the region over the months chosen.
# The request is export_spec_data() of the page's inputs (R/export_data.R), a pure reactive, and the
# download is export_run_data() under a progress bar, inside the download itself, as in the Export
# dialog (R/mod_export.R). Everything the user sets is an input set in the browser: the server never
# updates an input, so no echo can replay (the button "All months available" sets the four selects
# in the browser, www/range.js).
# The map is the image module of the Maps page (R/mod_map.R) under another id; it follows the month
# only while the Data page is shown, so the Maps page sends nothing more than before.

#' The opening state of the Data page from WFS_PORTAL_OPEN (a check in a headless browser): `data`
#' opens the app on the Data page.
data_page_state <- function(hook = Sys.getenv("WFS_PORTAL_OPEN", "")) {
  parts <- strsplit(hook, ":", fixed = TRUE)[[1]]
  list(open = length(parts) > 0 && identical(parts[1], "data"))
}

#' What the page offers for a product, as the choices of its checkboxes (the label names the value
#' of names(DATA_ITEMS)): the samples only for a product that carries them, the ESRI ASCII grids
#' only for square cells, the NetCDF file only where ncdf4 is installed.
data_page_items <- function(product, netcdf = netcdf_available()) {
  src <- product$credit$samples
  c("Monthly table: the time series of the region, one row per month" = "monthly",
    "Cell values: every grid cell with its longitude and latitude, in every month" = "values",
    if (!is.null(product$samples)) stats::setNames("samples", sprintf("Samples: the %s in the region", if (is.null(src)) "samples" else src)),
    if (is.null(ascii_refusal(product))) c("Maps as ESRI ASCII grids: one per month, for a GIS" = "ascii"),
    if (isTRUE(netcdf)) c("Maps as one NetCDF file" = "netcdf"))
}

#' The page's tags, a pure function of the product. The months open on the year of the last month.
#' @param site   the preset (not used by the tags; the server reads its row limit).
#' @param netcdf offer the NetCDF file (netcdf_available()).
mod_data_ui <- function(id, product, site = NULL, netcdf = netcdf_available()) {
  ns <- shiny::NS(id)
  vm <- product$viewer_months; last <- vm[length(vm)]
  years <- unique(substr(vm, 1, 4))
  first_of_year <- vm[substr(vm, 1, 4) == substr(last, 1, 4)][1]
  # the map's wrapper has the shape of the main panel, so the image fills it edge to edge; its width is the
  # column's, or less where the window is short (the room kept for the rest of the page is the stylesheet's)
  sz <- product$style$sizes$main
  map_shape <- sprintf("aspect-ratio: %s / %s; width: min(100%%, calc((100vh - var(--data-map-room, 420px)) * %s / %s));", sz$w, sz$h, sz$w, sz$h)
  htmltools::div(class = "data-page",
    htmltools::div(class = "data-form",
      htmltools::h2(class = "data-title", sprintf("Data: %s", product$name)),
      shiny::checkboxGroupInput(ns("items"), "What", choices = data_page_items(product, netcdf), selected = "monthly", width = "100%"),
      shiny::conditionalPanel("input.items && input.items.indexOf('values') > -1", ns = ns,
        htmltools::div(class = "data-zeros", shiny::checkboxInput(ns("positive"), "Cell values above zero only (the zeros left out)", value = FALSE, width = "100%"))),
      htmltools::div(class = "data-label", "Months"),
      month_range_ui(ns, first_of_year, last, years),
      # sets the four selects in the browser (www/range.js): the ids by their prefix, the two ends as yrmo
      htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm range-all", `data-prefix` = ns(""), `data-from` = vm[1], `data-to` = last,
                             title = "set From and To to the first and the last month of the record",
                             sprintf("All months available (%s to %s)", month_short(vm[1]), month_short(last))),
      htmltools::div(class = "data-label", "Region"),
      htmltools::div(class = "data-region", "The whole domain: every grid cell with data."),
      shiny::uiOutput(ns("summary")),
      shiny::conditionalPanel("output.ok == 'yes'", ns = ns, class = "data-download", shiny::downloadButton(ns("download"), "Download", class = "btn-primary"))),
    htmltools::div(class = "data-view",
      htmltools::div(class = "data-map", style = map_shape, mod_map_ui(ns("base"))),
      htmltools::div(class = "data-series", shiny::plotOutput(ns("series"), height = "100%"))))
}

#' The request the page's inputs describe, as an export_spec_data(); NULL while the month selects
#' have not reported. With no box ticked the request is refused with its reason.
#' @param input a list of the page's inputs (items, positive, and the four of the month range).
data_request <- function(product, input, limits = export_limits_data(), netcdf = netcdf_available()) {
  r <- month_range_of(input)
  if (is.null(r)) return(NULL)
  export_spec_data(product, from = r$from, to = r$to, region = region_domain(), items = if (is.null(input$items)) character(0) else input$items,
                   zeros = !isTRUE(input$positive), limits = limits, netcdf = netcdf)
}

#' The series of a region over the months of a request: the product's total over the region's data
#' cells, month by month, drawn by the series function of the Maps page (draw_series(): the line,
#' the January ticks) on white, without the eras and their legend, which a small plot has no room
#' for, and with a title that names the region. Nothing is drawn for a product whose total is not a
#' metric of its style.
draw_region_series <- function(product, rr, months) {
  total <- product$total_column; st <- product$style
  if (is.null(st$series$metrics[[total]])) return(invisible(NULL))
  S <- product$summary[match(months, product$summary$yrmo), , drop = FALSE]
  S[[total]] <- unname(colSums(product$values[rr$cells, months, drop = FALSE]))
  M <- product$months[match(months, product$months$yrmo), , drop = FALSE]
  op <- graphics::par(mar = c(2.2, 4.4, 1.9, 0.8)); on.exit(graphics::par(op), add = TRUE)
  draw_series(S, M, st, metric = total, viewer_months = months, at = NULL, title = FALSE, eras = FALSE, cex_axis = 0.9, cex_lab = 0.9)
  graphics::mtext(sprintf("Total %s in %s", total, region_label(rr)), side = 3, line = 0.5, cex = 1, font = 2)
  invisible(NULL)
}

#' @param month   the month control (list(yrmo = reactive, index = reactive)), at the panels' pace.
#' @param site    the preset (export$max_rows).
#' @param root    the app directory: the cache of the map and ATTRIBUTION.md for the download.
#' @param active  a reactive that is TRUE while the Data page is shown, or NULL (always): the map
#'                follows the month only then.
#' @param current a reactive that gives the product in the palette the screen shows, or NULL (the product).
mod_data_server <- function(id, product, month, site = NULL, root = ".", active = NULL, current = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    limits <- export_limits_data(site)
    spec <- shiny::reactive(data_request(product, shiny::reactiveValuesToList(input), limits))
    output$summary <- shiny::renderUI({
      s <- spec()
      if (is.null(s)) return(NULL)
      if (isTRUE(s$ok)) htmltools::div(class = "export-summary", htmltools::div(s$label), lapply(s$notes, function(x) htmltools::div(class = "data-note", x)))
      else htmltools::div(class = "export-summary export-refused", s$message)
    })
    output$ok <- shiny::renderText(if (isTRUE(spec()$ok)) "yes" else "no")
    shiny::outputOptions(output, "ok", suspendWhenHidden = FALSE)   # no element shows it: the download button's panel reads it
    output$download <- shiny::downloadHandler(
      filename = function() spec()$name,
      content = function(file) {
        s <- spec()
        if (!isTRUE(s$ok)) stop("The download cannot be made", call. = FALSE)
        shiny::withProgress(message = "Preparing the download", value = 0, {
          tryCatch(
            export_run_data(product, s, file, root = root, progress = function(i, n) shiny::setProgress(i / n, detail = sprintf("%s of %s", fmt_n(i), fmt_n(n)))),
            error = function(e) {   # the browser shows a failed download; the page says why
              shiny::showNotification(conditionMessage(e), type = "error", duration = NULL)
              stop(e)
            })
        })
      })
    shiny::outputOptions(output, "download", suspendWhenHidden = FALSE)   # the button is hidden while a request is refused and while another page shows
    # the map of the month shown, in the palette shown, while this page is shown
    shown <- function() is.null(active) || isTRUE(active())
    here <- list(yrmo = shiny::reactive({ shiny::req(shown()); month$yrmo() }), index = month$index)
    mod_map_server("base", if (is.null(current)) product else current, here, root)
    # the series of the region over the months chosen: drawn when the request changes, not per month
    output$series <- shiny::renderPlot({
      s <- spec()
      shiny::req(isTRUE(s$ok))
      draw_region_series(product, s$region, s$months)
    }, res = 96)
    invisible(list(spec = spec))
  })
}
