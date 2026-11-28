# The region of the app (issue #19): the part of the grid that the Dashboard shows and that a data
# download covers. It is chosen once, in the sidebar under the month control, and both pages use
# it: the whole domain, a bounding box (typed into four fields, or dragged on either map) or a free
# region (a set of grid cells made on either map with a lasso or a brush). Issue #3 built these
# controls into the form of the Data Export page; they are the same controls, with the same input
# names, under a namespace of their own (<product>-region-).
# Everything the user sets is an input set in the browser: the server never updates an input, so no
# echo can replay (a drag writes the four fields of a box, a stroke the field that holds a free
# region; www/draw.js). The module turns the inputs into a region (region_of_inputs()), has
# R/region.R judge it (region_resolve(), the one place that does), says in one line what the region
# holds or why it cannot be used, and hands the region to the pages. Each page draws it on its own
# map with the message of region_overlay_message() (www/region.js).

#' The Region block of the sidebar. The sidebar is narrow and already long, so the block is kept
#' short: the three choices on one row, as the buttons of one control (radio buttons, shown as a
#' row of buttons by the stylesheet; each carries its longer wording as its tooltip); under them,
#' for a box, its four edges two to a row, which commit on Enter or on leaving the field, so a
#' half-typed number is not judged; for a free region, the tools and their settings and the field
#' that is not shown and holds the region, one character per grid cell, which www/draw.js writes at
#' the end of every stroke and which reports as a typed text does; then, for a box or a free
#' region, the line that states it. The rules of a box and of a free region, in the wording of the
#' Data Export page of issue #3, are in a line that unfolds. The block opens on the region of
#' WFS_PORTAL_OPEN (data_page_state()).
mod_region_ui <- function(id, product) {
  ns <- shiny::NS(id)
  ext <- as.numeric(product$grid$extent)
  open <- data_page_state()
  if (is.null(open$box)) open$box <- ext[c(1, 2, 3, 4)]   # the fields open on the grid's own edges
  C <- product$cells; cb <- open$cells_box
  open$cells <- if (is.null(cb)) "" else paste(as.integer(C$lon >= cb[1] & C$lon <= cb[2] & C$lat >= cb[3] & C$lat <= cb[4]), collapse = "")
  # a choice among a few, on one row: its radio buttons, each named with its longer wording as the tooltip
  pick <- function(k, label, selected, ...) {
    opts <- list(...)
    htmltools::div(class = "region-seg", shiny::radioButtons(ns(k), label, selected = selected, inline = TRUE, width = "100%", choiceValues = names(opts),
                                                               choiceNames = unname(lapply(opts, function(o) htmltools::span(title = o[[2]], o[[1]])))))
  }
  edge <- function(k, label, v) shiny::numericInput(ns(k), label, value = v, step = 0.1, width = "7rem", updateOn = "blur")
  rules <- function(title, ...) htmltools::tags$details(class = "region-rules", htmltools::tags$summary(title), lapply(list(...), htmltools::div))
  htmltools::div(class = "region-block",
    pick("region", "Region", open$region, domain = c("Whole domain", "The whole domain: every grid cell with data"), box = c("Box", "A bounding box: typed, or drawn on the map"),
         cells = c("Free region", "A free region: outlined or shaded on the map")),
    shiny::conditionalPanel("input.region == 'box'", ns = ns,
      htmltools::div(class = "data-box", edge("west", "West", open$box[1]), edge("east", "East", open$box[2]), edge("south", "South", open$box[3]), edge("north", "North", open$box[4])),
      # the drawn box (www/draw.js): a drag on a map writes the four fields in the browser, so drawing is another way of typing
      htmltools::div(class = "region-hint data-draw-hint", "Type the edges, or draw the box: drag across the map."),
      rules("How a box is read",
            sprintf("Decimal degrees; west of Greenwich is negative. The grid runs from %s to %s and from %s to %s. A cell is in the box when its center is; a sample by its own position.",
                    fmt_num(ext[1]), fmt_num(ext[2]), fmt_num(ext[3]), fmt_num(ext[4])),
            "Or draw it: drag across the map, and the box takes the whole grid cells under the drag.")),
    shiny::conditionalPanel("input.region == 'cells'", ns = ns,
      htmltools::div(class = "data-free",
        htmltools::div(class = "region-tools",
          pick("tool", NULL, "lasso", lasso = c("Lasso", "Lasso: outline an area"), brush = c("Brush", "Brush: shade cells")),
          pick("stroke", NULL, "add", add = c("Add", "Add to the region"), erase = c("Erase", "Erase from it"))),
        shiny::conditionalPanel("input.tool == 'brush'", ns = ns,
          pick("brush", NULL, "3", `1` = c("1 cell wide", "The brush shades the cell under it"), `3` = c("3 cells", "The brush is 3 cells wide"), `5` = c("5 cells", "The brush is 5 cells wide"))),
        htmltools::div(class = "data-free-buttons",
          htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm region-undo", `data-prefix` = ns(""), title = "take back the last stroke", "Undo"),
          htmltools::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm region-clear", `data-prefix` = ns(""), title = "empty the region", "Clear")),
        htmltools::div(class = "region-cells-field", shiny::textInput(ns("cells"), NULL, value = open$cells))),
      htmltools::div(class = "region-hint", "Outline or shade the region on the map, stroke by stroke."),
      rules("How a free region is read",
            "Draw on the map: the lasso takes the grid cells inside its outline, the brush the cells it passes over. Each stroke adds to the region, or takes from it with Erase. A cell is in the region when it is outlined or shaded; a sample when its cell is, so a land cell brings its coastal stations.")),
    # the line that reads the longitude and the latitude under the pointer on the Dashboard's map, and the box under a drag
    # (www/region.js, www/draw.js: the map's wrapper names it); room for two lines, so the block does not move while it reads
    shiny::conditionalPanel("input.region == 'box' || input.region == 'cells'", ns = ns,
      htmltools::div(id = ns("readout"), class = "region-readout region-readout-side", "Point at the map to read a longitude and a latitude.")),
    shiny::uiOutput(ns("status"), class = "region-status"))
}

#' The line of the block that states the region: the grid cells with data it holds, in words, and
#' their area, with the notes of the region under it (a box cut at the grid's edge, the cells of a
#' free region that carry no data); or, in red, why the region cannot be used. Nothing for the
#' whole domain, which the choice itself names.
region_status_tag <- function(rr) {
  if (!isTRUE(rr$ok)) return(htmltools::div(class = "region-status-line region-refused-line", rr$message))
  if (identical(rr$region$type, "domain")) return(NULL)
  htmltools::tagList(
    htmltools::div(class = "region-status-line", sprintf("%s in %s, %s km2", count_of(rr$n_cells, "grid cell"), region_label(rr), fmt_n(round(rr$km2)))),
    lapply(rr$notes, function(x) htmltools::div(class = "data-note", x)))
}

#' The region of a session, from the block's inputs.
#' @return list(given, resolved, prefix): two reactives, the region as given (region_of_inputs())
#'   and as resolved against the product (region_resolve()), and the prefix of the block's inputs,
#'   by which a map's wrapper names them to www/draw.js.
mod_region_server <- function(id, product) {
  shiny::moduleServer(id, function(input, output, session) {
    n <- nrow(product$cells)
    # the six inputs that make the region, and no other: the tools' settings do not change it
    given <- shiny::reactive(region_of_inputs(list(region = input$region, west = input$west, east = input$east, south = input$south, north = input$north, cells = input$cells), n))
    resolved <- shiny::reactive(region_resolve(given(), product))
    output$status <- shiny::renderUI(region_status_tag(resolved()))
    list(given = given, resolved = resolved, prefix = session$ns(""))
  })
}

#' The region the inputs describe: a box from its four fields, a free region from the field that
#' holds its cells (one character per grid cell), else the whole domain. Nothing is judged here.
#' @param input a list of the region's inputs (region, west, east, south, north, cells).
#' @param n     the number of cells of the grid.
region_of_inputs <- function(input, n) {
  if (identical(input$region, "box")) region_box(input$west, input$east, input$south, input$north)
  else if (identical(input$region, "cells")) region_mask(input$cells, n)   # the free region as the browser holds it
  else region_domain()
}

#' The message that draws a region over a map (www/region.js): for a box its four edges as typed,
#' whether it can be used, and the cells it holds as a string of 0 and 1 in cell order (the data
#' cells of the region; the script dims the others); for a free region the cells as given
#' (`listed`, for its outline: land cells among them) and the data cells among them (`mask`);
#' nothing to draw for the whole domain. The grid and the plot region of the image travel with it,
#' so the script needs no other message. The server decides which cells a region holds; the
#' browser shades what it is told.
#' @param given       the region as given (region_of_inputs()).
#' @param rr          the same region resolved (region_resolve()); not read for the whole domain.
#' @param plot_region map_region(product, root): the plot region of the main panel (plt, usr).
#' @param target      the id of the overlay.
region_overlay_message <- function(product, given, rr, plot_region, target) {
  g <- product$grid; n <- nrow(product$cells)
  msg <- list(id = target, type = "domain", ncols = g$ncols, nrows = g$nrows, extent = I(as.numeric(g$extent)), plt = I(as.numeric(plot_region$plt)), usr = I(as.numeric(plot_region$usr)))
  if (identical(given$type, "cells")) {
    msg$type <- "cells"; msg$ok <- isTRUE(rr$ok)
    if (is.null(given$problem) && length(given$cells)) msg$listed <- paste(as.integer(seq_len(n) %in% given$cells), collapse = "")   # drawn as given, also when it holds no data cell
    if (isTRUE(rr$ok)) msg$mask <- paste(as.integer(seq_len(n) %in% rr$cells), collapse = "")
    return(msg)
  }
  if (!identical(given$type, "box")) return(msg)
  edges <- c(given$west, given$east, given$south, given$north)
  msg$type <- "box"; msg$ok <- isTRUE(rr$ok)
  msg$box <- if (anyNA(edges)) NULL else I(edges)
  if (isTRUE(rr$ok)) msg$mask <- paste(as.integer(seq_len(n) %in% rr$cells), collapse = "")
  msg
}
