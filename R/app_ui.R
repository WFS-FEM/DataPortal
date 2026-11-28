# The page: a navbar with the site title, the palette toggle and the month control in a sidebar on the
# left (the month control shared by every product), one panel per enabled product (no product tabs when there is one) and a footer that names
# the data behind the maps. The panels are images from the pre-render cache and a few text outputs;
# the layout is CSS grid (www/portal.css), not cards, so the maps carry no frames.

#' The months the month control offers: the ascending union of the products' viewer months.
union_months <- function(products) sort(unique(unlist(lapply(products, function(p) p$viewer_months), use.names = FALSE)))

#' A file of www/ with a version stamp (the first bytes of its md5) so that a changed stylesheet or
#' script is never served from a browser's cache after a restart; the bare name when the file is not
#' at hand (the tests render the page from another folder).
www_href <- function(file) {
  p <- file.path("www", file)
  if (!file.exists(p)) return(file)
  paste0(file, "?v=", substr(unname(tools::md5sum(p)), 1, 8))
}

#' The value of a product's Data page in the navbar (input$nav): "<id>-data".
data_nav_value <- function(product) paste0(product$id, "-data")

app_ui <- function(site, products) {
  months <- union_months(products)
  one <- length(products) == 1
  # the Data pages (issue #3): one page "Data" for one product, a menu "Data" of the products for several
  data_panels <- lapply(products, function(p) bslib::nav_panel(title = if (one) "Data Export" else p$short, value = data_nav_value(p), mod_product_data_ui(p$id, p, site)))
  panels <- c(lapply(products, function(p) bslib::nav_panel(title = if (one) "Dashboard" else p$short, value = p$id, mod_product_ui(p$id, p, site$layout))),
              if (one) data_panels else list(do.call(bslib::nav_menu, c(list(title = "Data Export"), unname(data_panels)))),
              list(bslib::nav_panel(title = "About", value = "about", about_ui(site, products))))
  args <- c(list(title = site$title, id = "nav", fillable = FALSE,
                 selected = if (data_page_state()$open) data_nav_value(products[[1]]) else NULL,   # WFS_PORTAL_OPEN=data: the app opens on the Data page
                 sidebar = bslib::sidebar(width = 330, open = TRUE, title = NULL,
                                          mod_month_ui("month", months, site,   # the palette toggle under the month buttons, above the play speed
                                                       above_speed = lapply(unname(products), function(p) mod_product_palette_ui(p$id, p))),
                                          lapply(unname(products), function(p) mod_product_sidebar_ui(p$id, p)),
                                          mod_month_help_ui()),                                                    # the keys hint, at the foot
                 header = htmltools::tags$head(
                   htmltools::tags$link(rel = "stylesheet", href = www_href("portal.css")),
                   htmltools::tags$script(src = www_href("panels.js")),
                   htmltools::tags$script(src = www_href("keys.js")),
                   htmltools::tags$script(src = www_href("series.js")),
                   htmltools::tags$script(src = www_href("hover.js")),
                   htmltools::tags$script(src = www_href("preload.js")),
                   htmltools::tags$script(src = www_href("range.js")),
                   htmltools::tags$script(src = www_href("region.js")),
                   htmltools::tags$script(src = www_href("draw.js")),
                   htmltools::tags$script(src = www_href("regionview.js"))),
                 footer = footer_ui(products)),
            unname(panels))
  do.call(bslib::page_navbar, args)
}

#' The footer line of a product: the data commit, the build date, the sample end date, the schema and the render key.
footer_ui <- function(products) {
  lines <- lapply(products, function(p) {
    s <- p$source
    sha <- if (is.null(s$fetched_commit)) "local copy" else substr(s$fetched_commit, 1, 7)
    link <- if (is.null(s$fetched_commit)) sha else htmltools::tags$a(href = sprintf("https://github.com/%s/tree/%s/%s", p$origin$repo, s$fetched_commit, p$origin$path), sha, target = "_blank")
    htmltools::div(class = "footer-line",
      sprintf("%s. Data: %s @ ", p$name, p$bundle_id), link,
      if (!is.null(s$fetched_at)) sprintf(" (fetched %s)", substr(s$fetched_at, 1, 10)) else "",
      if (!is.null(s$built_at)) sprintf(" . maps built %s", substr(s$built_at, 1, 10)) else "",
      if (!is.null(s$samples_to)) sprintf(" . FWC samples through %s", s$samples_to) else "",
      sprintf(" . schema %s . render %s", s$schema_version, p$key))
  })
  htmltools::div(class = "portal-footer", unname(lines))
}
