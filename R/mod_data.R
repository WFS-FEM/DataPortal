# The Data page (issue #3): the data behind the maps as a download. A page of the navbar beside the
# maps: on the left what to download (the tables and the maps as grids, as checkboxes), the months
# (From and To, and a button that sets them to the whole record), one line that says what the
# download will hold or why it cannot be made, and the Download button; on the right the map of the
# month the sidebar shows, with the region drawn over it, and the series of the region over the
# months chosen. The region of a download is the app's region, chosen in the sidebar and shared
# with the Dashboard (issue #19; R/mod_region.R): the page takes it from that module.
# The request is export_spec_data() of the page's inputs and the region (R/export_data.R), a pure
# reactive, and the download is export_run_data() under a progress bar, inside the download itself,
# as in the Export dialog (R/mod_export.R). Everything the user sets is an input set in the
# browser: the server never updates an input, so no echo can replay (the button "All months
# available" sets the four selects in the browser, www/range.js; a drag on the map writes the four
# fields of a box in the browser, and a stroke of the lasso or the brush writes the field that
# holds a drawn region, www/draw.js).
# The map is the image module of the Maps page (R/mod_map.R) under another id; it follows the month
# only while the Data page is shown, so the Maps page sends nothing more than before.

#' The opening state of the app from WFS_PORTAL_OPEN (a check in a headless browser): `data` opens
#' it on the Data page; `data:box:<west>,<east>,<south>,<north>` there on a box; `data:cells` on a
#' drawn region with no cell yet, and `data:cells:<west>,<east>,<south>,<north>` on the drawn region
#' of the grid cells whose centers lie in that box. The same with `region` in place of `data`
#' (`region:box:...`, `region:cells`, `region:cells:...`) opens on that region and stays on the
#' Dashboard (issue #19): the region is the app's, set in the sidebar (R/mod_region.R).
#' @return list(open, region, box, cells_box): whether the app opens on the Data page; the choice
#'   of the region ("domain", "box" or "cells"); the four edges of a box; the box whose cells make
#'   the drawn region.
data_page_state <- function(hook = Sys.getenv("WFS_PORTAL_OPEN", "")) {
  parts <- strsplit(hook, ":", fixed = TRUE)[[1]]
  open <- length(parts) > 0 && identical(parts[1], "data")
  reads <- open || (length(parts) > 0 && identical(parts[1], "region"))   # the heads that set a region
  four <- function() { v <- suppressWarnings(as.numeric(strsplit(parts[3], ",", fixed = TRUE)[[1]])); if (length(v) == 4 && !anyNA(v)) v else NULL }
  box <- if (reads && length(parts) == 3 && identical(parts[2], "box")) four() else NULL
  cells <- reads && length(parts) >= 2 && identical(parts[2], "cells")
  list(open = open, region = if (cells) "cells" else if (is.null(box)) "domain" else "box", box = box, cells_box = if (cells && length(parts) == 3) four() else NULL)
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
#' @param region_prefix the prefix of the inputs of the app's region (R/mod_region.R; issue #19), by
#'   which the map's wrapper names them to the script that draws a region on it (www/draw.js).
mod_data_ui <- function(id, product, site = NULL, netcdf = netcdf_available(), region_prefix = shiny::NS(id)("")) {
  ns <- shiny::NS(id)
  vm <- product$viewer_months; last <- vm[length(vm)]
  years <- unique(substr(vm, 1, 4))
  first_of_year <- vm[substr(vm, 1, 4) == substr(last, 1, 4)][1]
  # the map's wrapper has the shape of the main panel, so the image fills it edge to edge; its width is the
  # column's, or less where the window is short (the room kept for the rest of the page is the stylesheet's)
  sz <- product$style$sizes$main
  map_shape <- sprintf("aspect-ratio: %s / %s; width: min(100%%, calc((100vh - var(--data-map-room, 420px)) * %s / %s));", sz$w, sz$h, sz$w, sz$h)
  htmltools::tagList(htmltools::div(class = "data-page",
    htmltools::div(class = "data-form",
      htmltools::h2(class = "data-title", sprintf("Data Export: %s", product$name)),
      shiny::checkboxGroupInput(ns("items"), "What", choices = data_page_items(product, netcdf), selected = "monthly", width = "100%"),
      shiny::conditionalPanel("input.items && input.items.indexOf('values') > -1", ns = ns,
        htmltools::div(class = "data-zeros", shiny::checkboxInput(ns("positive"), "Cell values above zero only (the zeros left out)", value = FALSE, width = "100%"))),
      htmltools::div(class = "data-label", "Months"),
      month_range_ui(ns, first_of_year, last, years),
      # sets the four selects in the browser (www/range.js): the ids by their prefix, the two ends as yrmo
      htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm range-all", `data-prefix` = ns(""), `data-from` = vm[1], `data-to` = last,
                             title = "set From and To to the first and the last month of the record",
                             sprintf("All months available (%s to %s)", month_short(vm[1]), month_short(last))),
      # the region is the app's (issue #19): chosen in the sidebar, the same on the Dashboard; the line below names it in the request
      htmltools::div(class = "data-label", "Region"),
      htmltools::div(class = "export-hint data-region-hint", "Chosen in the sidebar, under Region: the whole domain, a box or a drawn region, the same as on the Dashboard. A box or a drawn region can be drawn on the map of this page."),
      shiny::uiOutput(ns("summary")),
      shiny::conditionalPanel("output.ok == 'yes'", ns = ns, class = "data-download", shiny::downloadButton(ns("download"), "Download", class = "btn-primary"))),
    htmltools::div(class = "data-view",
      # the map with the region drawn over it (www/region.js): the overlay shares the image's box, in fractions of it;
      # data-prefix names the region's inputs to the script that draws a region (www/draw.js: the region's choice, the four fields, the field of the cells)
      htmltools::div(class = "data-map", style = map_shape, `data-prefix` = region_prefix, mod_map_ui(ns("base")),
                     htmltools::tags$svg(id = ns("overlay"), class = "region-overlay", viewBox = "0 0 1 1", preserveAspectRatio = "none", `aria-hidden` = "true")),
      htmltools::div(class = "data-series", shiny::plotOutput(ns("series"), height = "100%")))),
    data_readme_ui(product, netcdf))
}

#' The README of a download on the page, under the form and the map (Holden, 24 Nov 2026): what each
#' file is (data_descriptions()), a table of the columns of each of the four tables with their
#' definitions (data_columns()), what to know before using the data (data_cautions()) and the
#' provenance. The parts of a README that belong to one request (the region as resolved, the months,
#' the checks) are in the README.txt of each download.
data_readme_ui <- function(product, netcdf = netcdf_available()) {
  about <- data_descriptions(product)
  tables <- c(monthly = "The monthly table", values = "The cell values", if (!is.null(product$samples)) c(samples = "The samples"), grid = "The grid cells",
              region = "The region's cells, in the download of a drawn region")
  grids <- c(if (is.null(ascii_refusal(product))) "ascii", if (isTRUE(netcdf)) "netcdf")
  body <- function(x) sub("^[^:]*: ", "", x)   # the description without its leading name, which the heading gives
  columns <- function(k) {
    d <- data_columns(product, k)
    htmltools::tags$table(class = "table table-sm data-columns",
      htmltools::tags$thead(htmltools::tags$tr(htmltools::tags$th("Column"), htmltools::tags$th("Description"))),
      htmltools::tags$tbody(lapply(seq_along(d), function(i) htmltools::tags$tr(htmltools::tags$td(htmltools::tags$code(names(d)[i])), htmltools::tags$td(d[[i]])))))
  }
  htmltools::div(class = "data-readme",
    htmltools::h2(class = "data-title", "About the files"),
    htmltools::p("Every download is one zip with the files chosen above, the table of the region's grid cells and a README.txt. The README states the region and the months of that download and the checks made on its files before it was delivered; the rest of it is below."),
    lapply(names(tables), function(k) htmltools::tagList(
      htmltools::h3(class = "data-file", tables[[k]], htmltools::span(class = "data-file-count", sprintf("%s columns", length(data_columns(product, k))))),
      htmltools::p(body(about[[k]])), columns(k))),
    if (length(grids)) htmltools::tagList(
      htmltools::h3(class = "data-file", "The maps as grids"),
      lapply(grids, function(k) htmltools::p(about[[k]]))),
    htmltools::h3(class = "data-file", "Before you use the data"),
    htmltools::tags$ul(lapply(data_cautions(product, grids = length(grids) > 0), htmltools::tags$li)),
    htmltools::h3(class = "data-file", "Provenance"),
    lapply(c(export_footer(product), bundle_line(product)), function(x) htmltools::div(class = "data-provenance", x)),
    htmltools::p(class = "data-provenance", "The full attribution is on the About page and in the README.txt of every download."))
}

#' The request the page's inputs describe, as an export_spec_data(); NULL while the month selects
#' have not reported. With no box ticked the request is refused with its reason.
#' @param input  a list of the page's inputs (items, positive, and the four of the month range).
#' @param region the region of the download: the app's region as the module of R/mod_region.R gives
#'   it (as given or resolved); by default the region that `input` itself describes, when the list
#'   also holds the region's inputs (region_of_inputs()).
data_request <- function(product, input, limits = export_limits_data(), netcdf = netcdf_available(), region = region_of_inputs(input, nrow(product$cells))) {
  r <- month_range_of(input)
  if (is.null(r)) return(NULL)
  export_spec_data(product, from = r$from, to = r$to, region = region, items = if (is.null(input$items)) character(0) else input$items,
                   zeros = !isTRUE(input$positive), limits = limits, netcdf = netcdf)
}

#' The message that draws the region of a list of inputs over the map: region_overlay_message()
#' (R/mod_region.R) of the region those inputs describe.
#' @param region map_region(product, root): the plot region of the main panel (plt, usr).
#' @param target the id of the overlay.
region_message <- function(product, input, region, target) {
  given <- region_of_inputs(input, nrow(product$cells))
  region_overlay_message(product, given, if (identical(given$type, "domain")) NULL else region_resolve(given, product), region, target)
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
#' @param region  the app's region, the reactives that mod_region_server() returns (given, resolved),
#'                or NULL: the whole domain.
mod_data_server <- function(id, product, month, site = NULL, root = ".", active = NULL, current = NULL, region = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    limits <- export_limits_data(site)
    if (is.null(region)) { whole <- region_resolve(region_domain(), product); region <- list(given = function() whole$region, resolved = function() whole) }
    spec <- shiny::reactive(data_request(product, shiny::reactiveValuesToList(input), limits, region = region$resolved()))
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
    # the region on the map (www/region.js): the box as typed or the outline of a drawn region, and the cells it holds, sent when the region changes
    plot_region <- map_region(product, root)
    shiny::observeEvent(region$resolved(), {
      send_panel(session, "portal-region", region_overlay_message(product, region$given(), region$resolved(), plot_region, session$ns("overlay")))
    }, ignoreNULL = FALSE)
    # the series of the region over the months chosen: drawn when the request changes, not per month
    output$series <- shiny::renderPlot({
      s <- spec()
      shiny::req(isTRUE(s$ok))
      draw_region_series(product, s$region, s$months)
    }, res = 96)
    invisible(list(spec = spec))
  })
}
