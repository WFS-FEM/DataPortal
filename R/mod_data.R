# The Data page (issue #3): the data behind the maps as a download. A page of the navbar beside the
# maps: on the left what to download (the tables and the maps as grids, as checkboxes), the months
# (From and To, and a button that sets them to the whole record), the region, one line that says
# what the download will hold or why it cannot be made, and the Download button; on the right the
# map of the month the sidebar shows and the series of the region over the months chosen.
# The request is export_spec_data() of the page's inputs (R/export_data.R), a pure reactive, and the
# download is export_run_data() under a progress bar, inside the download itself, as in the Export
# dialog (R/mod_export.R). Everything the user sets is an input set in the browser: the server never
# updates an input, so no echo can replay (the button "All months available" sets the four selects
# in the browser, www/range.js; a drag on the map writes the four fields of a box in the browser,
# and a stroke of the lasso or the brush writes the field that holds a free region, www/draw.js).
# The map is the image module of the Maps page (R/mod_map.R) under another id; it follows the month
# only while the Data page is shown, so the Maps page sends nothing more than before.

#' The opening state of the Data page from WFS_PORTAL_OPEN (a check in a headless browser): `data`
#' opens the app on the Data page; `data:box:<west>,<east>,<south>,<north>` on a box;
#' `data:cells` on a free region with no cell yet, and `data:cells:<west>,<east>,<south>,<north>`
#' on the free region of the grid cells whose centers lie in that box.
data_page_state <- function(hook = Sys.getenv("WFS_PORTAL_OPEN", "")) {
  parts <- strsplit(hook, ":", fixed = TRUE)[[1]]
  open <- length(parts) > 0 && identical(parts[1], "data")
  four <- function() { v <- suppressWarnings(as.numeric(strsplit(parts[3], ",", fixed = TRUE)[[1]])); if (length(v) == 4 && !anyNA(v)) v else NULL }
  box <- if (open && length(parts) == 3 && identical(parts[2], "box")) four() else NULL
  cells <- open && length(parts) >= 2 && identical(parts[2], "cells")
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
mod_data_ui <- function(id, product, site = NULL, netcdf = netcdf_available()) {
  ns <- shiny::NS(id)
  vm <- product$viewer_months; last <- vm[length(vm)]
  years <- unique(substr(vm, 1, 4))
  first_of_year <- vm[substr(vm, 1, 4) == substr(last, 1, 4)][1]
  # the map's wrapper has the shape of the main panel, so the image fills it edge to edge; its width is the
  # column's, or less where the window is short (the room kept for the rest of the page is the stylesheet's)
  ext <- as.numeric(product$grid$extent)
  open <- data_page_state()   # the region the page opens on: the whole domain, or the box or the free region of WFS_PORTAL_OPEN=data:...
  if (is.null(open$box)) open$box <- ext[c(1, 2, 3, 4)]   # the fields open on the grid's own edges
  # the free region as the page holds it: one character per cell, "1" for a cell of the region; empty until a stroke
  C <- product$cells; cb <- open$cells_box
  open$cells <- if (is.null(cb)) "" else paste(as.integer(C$lon >= cb[1] & C$lon <= cb[2] & C$lat >= cb[3] & C$lat <= cb[4]), collapse = "")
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
      htmltools::div(class = "data-label", "Region"),
      shiny::radioButtons(ns("region"), NULL, selected = open$region, width = "100%",
                          choices = c("The whole domain: every grid cell with data" = "domain", "A bounding box: typed, or drawn on the map" = "box",
                                      "A free region: outlined or shaded on the map" = "cells")),
      shiny::conditionalPanel("input.region == 'box'", ns = ns,
        # the four edges commit on Enter or on leaving the field, so a half-typed number is not judged
        htmltools::div(class = "data-box",
          shiny::numericInput(ns("west"), "West", value = open$box[1], step = 0.1, width = "7rem", updateOn = "blur"),
          shiny::numericInput(ns("east"), "East", value = open$box[2], step = 0.1, width = "7rem", updateOn = "blur"),
          shiny::numericInput(ns("south"), "South", value = open$box[3], step = 0.1, width = "7rem", updateOn = "blur"),
          shiny::numericInput(ns("north"), "North", value = open$box[4], step = 0.1, width = "7rem", updateOn = "blur")),
        htmltools::div(class = "export-hint data-box-hint", sprintf("Decimal degrees; west of Greenwich is negative. The grid runs from %s to %s and from %s to %s. A cell is in the box when its center is; a sample by its own position.",
                                                                    fmt_num(ext[1]), fmt_num(ext[2]), fmt_num(ext[3]), fmt_num(ext[4]))),
        # the drawn box (www/draw.js): a drag on the map writes the four fields in the browser, so drawing is another way of typing
        htmltools::div(class = "export-hint data-box-hint data-draw-hint", "Or draw it: drag across the map, and the box takes the whole grid cells under the drag.")),
      # the free region (www/draw.js): a set of cells made on the map with a lasso or a brush, stroke by stroke. The tools and
      # their settings are inputs of the browser; the region itself is the text of a field that is not shown, one character
      # per grid cell, which the script writes at the end of every stroke and which reports as a typed text does
      shiny::conditionalPanel("input.region == 'cells'", ns = ns,
        htmltools::div(class = "data-free",
          shiny::radioButtons(ns("tool"), NULL, inline = TRUE, selected = "lasso", width = "100%", choices = c("Lasso: outline an area" = "lasso", "Brush: shade cells" = "brush")),
          shiny::conditionalPanel("input.tool == 'brush'", ns = ns,
            shiny::radioButtons(ns("brush"), NULL, inline = TRUE, selected = "3", width = "100%", choices = c("1 cell wide" = "1", "3 cells" = "3", "5 cells" = "5"))),
          shiny::radioButtons(ns("stroke"), NULL, inline = TRUE, selected = "add", width = "100%", choices = c("Add to the region" = "add", "Erase from it" = "erase")),
          htmltools::div(class = "data-free-buttons",
            htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm region-undo", `data-prefix` = ns(""), title = "take back the last stroke", "Undo"),
            htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm region-clear", `data-prefix` = ns(""), title = "empty the region", "Clear")),
          htmltools::div(class = "region-cells-field", shiny::textInput(ns("cells"), NULL, value = open$cells))),
        htmltools::div(class = "export-hint data-box-hint", "Draw on the map: the lasso takes the grid cells inside its outline, the brush the cells it passes over. Each stroke adds to the region, or takes from it with Erase. A cell is in the region when it is outlined or shaded; a sample when its cell is, so a land cell brings its coastal stations.")),
      shiny::uiOutput(ns("summary")),
      shiny::conditionalPanel("output.ok == 'yes'", ns = ns, class = "data-download", shiny::downloadButton(ns("download"), "Download", class = "btn-primary"))),
    htmltools::div(class = "data-view",
      # the map with the region drawn over it (www/region.js): the overlay shares the image's box, in fractions of it;
      # data-prefix names the page's inputs to the script that draws a box (www/draw.js: the region's choice and the four fields)
      htmltools::div(class = "data-map", style = map_shape, `data-prefix` = ns(""), mod_map_ui(ns("base")),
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
              region = "The region's cells, in the download of a free region")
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
#' @param input a list of the page's inputs (items, positive, and the four of the month range).
data_request <- function(product, input, limits = export_limits_data(), netcdf = netcdf_available()) {
  r <- month_range_of(input)
  if (is.null(r)) return(NULL)
  region <- if (identical(input$region, "box")) region_box(input$west, input$east, input$south, input$north)
            else if (identical(input$region, "cells")) region_mask(input$cells, nrow(product$cells))   # the free region as the page holds it
            else region_domain()
  export_spec_data(product, from = r$from, to = r$to, region = region, items = if (is.null(input$items)) character(0) else input$items,
                   zeros = !isTRUE(input$positive), limits = limits, netcdf = netcdf)
}

#' The message that draws the region of the page's inputs over the map (www/region.js): for a box
#' its four edges as typed, whether it can be used, and the cells it holds as a string of 0 and 1 in
#' cell order (the data cells of the region; the script dims the others); for a free region the
#' cells as given (`listed`, for its outline: land cells among them) and the data cells among them
#' (`mask`), as the server read them from the page's field; nothing to draw for the whole domain.
#' The grid and the plot region of the image travel with it, so the script needs no other message.
#' The server decides which cells a region holds; the browser shades what it is told.
#' @param region map_region(product, root): the plot region of the main panel (plt, usr).
#' @param target the id of the overlay.
region_message <- function(product, input, region, target) {
  g <- product$grid; n <- nrow(product$cells)
  msg <- list(id = target, type = "domain", ncols = g$ncols, nrows = g$nrows, extent = I(as.numeric(g$extent)), plt = I(as.numeric(region$plt)), usr = I(as.numeric(region$usr)))
  if (identical(input$region, "cells")) {
    given <- region_mask(input$cells, n); rr <- region_resolve(given, product)
    msg$type <- "cells"; msg$ok <- isTRUE(rr$ok)
    if (is.null(given$problem) && length(given$cells)) msg$listed <- paste(as.integer(seq_len(n) %in% given$cells), collapse = "")   # drawn as given, also when it holds no data cell
    if (isTRUE(rr$ok)) msg$mask <- paste(as.integer(seq_len(n) %in% rr$cells), collapse = "")
    return(msg)
  }
  if (!identical(input$region, "box")) return(msg)
  b <- region_box(input$west, input$east, input$south, input$north)
  rr <- region_resolve(b, product)
  edges <- c(b$west, b$east, b$south, b$north)
  msg$type <- "box"; msg$ok <- isTRUE(rr$ok)
  msg$box <- if (anyNA(edges)) NULL else I(edges)
  if (isTRUE(rr$ok)) msg$mask <- paste(as.integer(seq_len(nrow(product$cells)) %in% rr$cells), collapse = "")
  msg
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
    # the region on the map (www/region.js): the box as typed and the cells it holds, sent when the region changes
    plot_region <- map_region(product, root)
    shiny::observeEvent(list(input$region, input$west, input$east, input$south, input$north, input$cells), {
      send_panel(session, "portal-region", region_message(product, shiny::reactiveValuesToList(input), plot_region, session$ns("overlay")))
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
