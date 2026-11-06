# An image panel: the pre-rendered PNG of one kind for the month shown (no R graphics per month).
# The <img> is built once by the UI and its source is swapped in place by a "portal-img" message
# (www/panels.js), so the old picture stays until the new one has loaded and nothing flashes when the
# months change quickly. mod_map is the main map; the class histogram, the value histogram and the
# samples panel are the same module with another kind. A month the product does not offer blanks the
# image; a missing PNG is rendered on first use (cache_month_files, the lazy path).

#' A transparent pixel: the source of an image before its first message and for a month without a panel.
BLANK_IMG <- "data:image/gif;base64,R0lGODlhAQABAAAAACH5BAEKAAEALAAAAAABAAEAAAICTAEAOw=="

#' Send a panel message to the browser and keep the last one per element for the tests (session$userData$panel_msgs).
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

#' The message that shows month m in an image element: its source, alt and title.
image_message <- function(product, kind, m, id, root = ".") {
  if (is.na(m) || !(m %in% product$viewer_months)) return(list(id = id, src = BLANK_IMG, alt = "no month", title = "no month"))
  cache_month_files(product, m, kinds = kind, root = root)
  list(id = id, src = cache_url(product, kind, m), alt = sprintf("%s, %s", kind, month_name(m)), title = month_name(m))
}

#' @param root the folder the cache lives under (the app directory; a temp folder in the tests).
mod_image_server <- function(id, product, month, kind, root = ".") {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observeEvent(month$yrmo(), send_panel(session, "portal-img", image_message(product, kind, month$yrmo(), session$ns("img"), root)))
  })
}

mod_map_ui <- function(id) mod_image_ui(id, "main")
mod_map_server <- function(id, product, month, root = ".") mod_image_server(id, product, month, "main", root)
