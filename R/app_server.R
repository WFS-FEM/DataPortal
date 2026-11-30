# The server: one month control over the union of the products' viewer months, then one product
# module per enabled product; every panel follows month$yrmo(), never the slider index, so a product
# lacking a month shows its placeholders and a shared control can drive products with different
# month lists. A thumbnail click asks the month control to jump through the shared `jump` value.
app_server <- function(site, products) {
  months <- union_months(products)
  function(input, output, session) {
    jump <- shiny::reactiveVal(NULL)
    month <- mod_month_server("month", months, site, keys = shiny::reactive(input$keys), jump = jump)
    nav <- shiny::reactive(input$nav)   # the page shown: a product's Data page follows the month only while it shows
    playing <- shiny::reactive(isTRUE(input$playing))   # the play is on (www/keys.js): a region's panels wait for its end (issue #19, step 5)
    for (p in products) mod_product_server(p$id, p, month, site, jump, nav = nav, playing = playing)
    if (nzchar(Sys.getenv("WFS_PORTAL_PROFILE", ""))) profile_flushes(month, session)
  }
}

#' Print the time from a month change to the end of its flush (WFS_PORTAL_PROFILE=1): the server side
#' of a frame; the browser's image decode comes on top.
profile_flushes <- function(month, session) {
  t0 <- NULL
  shiny::observeEvent(month$yrmo(), { t0 <<- Sys.time() }, priority = 1000, ignoreInit = TRUE)
  session$onFlushed(function() {
    if (!is.null(t0)) {
      cat(sprintf("flush %s: %.0f ms\n", shiny::isolate(month$yrmo()), 1000 * as.numeric(difftime(Sys.time(), t0, units = "secs"))))
      t0 <<- NULL
    }
  }, once = FALSE)
}
