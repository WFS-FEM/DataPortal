# An image panel: the pre-rendered PNG of one kind for the month shown (no R graphics per month).
# The <img> is built once by the UI and its source is swapped in place by a "portal-img" message
# (www/panels.js), so the old picture stays until the new one has loaded and nothing flashes when the
# months change quickly. mod_map is the main map; the class histogram, the value histogram and the
# samples panel are the same module with another kind. A month the product does not offer blanks the
# image; a missing PNG is rendered on first use (cache_month_files, the lazy path).
#
# The main map has a hover (www/hover.js): the tip names the cell under the pointer with the month's
# value ("Red tide: 584,321 cells/L"), or "Land / NA" off the data domain. The browser gets the grid,
# the plot region of the image (map_region) and the words once, in a "portal-map-grid" message, and
# the month's positive cells with their values in every "portal-img" message of the map; it does the
# pointer arithmetic itself, so nothing goes to the server while the pointer moves.

#' A transparent pixel: the source of an image before its first message and for a month without a panel.
BLANK_IMG <- "data:image/gif;base64,R0lGODlhAQABAAAAACH5BAEKAAEALAAAAAABAAEAAAICTAEAOw=="

#' Send a panel message to the browser and keep the last one per message id for the tests (session$userData$panel_msgs).
send_panel <- function(session, type, msg) {
  if (is.environment(session$userData)) {
    if (is.null(session$userData$panel_msgs)) session$userData$panel_msgs <- list()
    session$userData$panel_msgs[[msg$id]] <- c(list(type = type), msg)
  }
  session$sendCustomMessage(type, msg)
}

#' @param kind the cache kind: "main", "hist", "dist" or "samples" (also the image's class, panel-<kind>).
mod_image_ui <- function(id, kind = "main") {
  htmltools::tags$img(id = shiny::NS(id, "img"), class = paste("panel-img", paste0("panel-", kind)), src = BLANK_IMG, alt = "", draggable = "false")
}

#' The message that shows month m in an image element: its source, alt and title. With hover = TRUE
#' (the main map) it carries the month's positive cells and their values for the hover instead of a
#' title (the tip replaces the browser's own); I() keeps a single cell an array in the JSON.
image_message <- function(product, kind, m, id, root = ".", hover = FALSE) {
  if (is.na(m) || !(m %in% product$viewer_months)) {
    msg <- list(id = id, src = BLANK_IMG, alt = "no month", title = "no month")
    if (hover) msg <- c(msg[c("id", "src", "alt")], list(title = "", cells = I(integer(0)), vals = I(numeric(0))))
    return(msg)
  }
  cache_month_files(product, m, kinds = kind, root = root)
  msg <- list(id = id, src = cache_url(product, kind, m), alt = sprintf("%s, %s", kind, month_name(m)), title = month_name(m))
  if (hover) {
    v <- product$values[, m]
    on <- which(!is.na(v) & v > 0)
    msg$title <- ""
    msg$cells <- I(on)
    msg$vals <- I(unname(v[on]))
  }
  msg
}

#' The once-per-session message that gives the hover the grid of an image element: the shape and the
#' extent, the data domain as a string of 0 and 1 in cell order, the plot region of the main panel
#' (map_region: plt, usr) and the words of the tip (the product's short name, its units, the text off
#' the domain). `target` is the image; `id` names the message for the tests.
map_grid_message <- function(product, region, target) {
  g <- product$grid
  list(id = paste0(target, "-grid"), target = target, ncols = g$ncols, nrows = g$nrows, extent = I(as.numeric(g$extent)),
       domain = paste(as.integer(product$cells$domain), collapse = ""), plt = I(as.numeric(region$plt)), usr = I(as.numeric(region$usr)),
       label = product$short, units = product$units, na = "Land / NA")
}

#' A product argument as a function: a reactive (the palette variant shown, mod_product_server) as it
#' is, a plain product object wrapped.
product_fn <- function(product) if (is.function(product)) product else function() product

#' @param product the product object, or a reactive that returns it (the palette variant shown): the image
#'        follows the month and the product.
#' @param root  the folder the cache lives under (the app directory; a temp folder in the tests).
#' @param hover send the grid once and the values with every month (the main map).
#' @param frames the frames of a region for this kind of panel (region_frames(), R/region_view.R; issue
#'        #19, step 5), or NULL: with a region chosen the image shows the region's frame of the month,
#'        or is marked as waiting for it; without one, and for a module without frames, the message
#'        is the cache's picture, as before.
mod_image_server <- function(id, product, month, kind, root = ".", hover = FALSE, frames = NULL) {
  pr <- product_fn(product)
  shiny::moduleServer(id, function(input, output, session) {
    # the grid and the plot region are the same in every palette (the sizes and the margins do not change)
    if (hover) { p0 <- shiny::isolate(pr()); send_panel(session, "portal-map-grid", map_grid_message(p0, map_region(p0, root), session$ns("img"))) }
    if (is.null(frames)) {
      shiny::observeEvent(list(month$yrmo(), pr()$key), send_panel(session, "portal-img", image_message(pr(), kind, month$yrmo(), session$ns("img"), root, hover = hover)))
    } else {
      shiny::observeEvent(list(month$yrmo(), pr()$key, frames$view()), {
        id <- session$ns("img")
        msg <- frames$message(kind, pr(), month$yrmo(), id, plain = function() image_message(pr(), kind, month$yrmo(), id, root, hover = hover))
        if (!is.null(msg)) send_panel(session, "portal-img", msg)
      })
    }
  })
}

mod_map_ui <- function(id) mod_image_ui(id, "main")
mod_map_server <- function(id, product, month, root = ".") mod_image_server(id, product, month, "main", root, hover = TRUE)
