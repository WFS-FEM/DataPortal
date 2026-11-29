# The Data page (issue #3): the shared month selects, the page's tags, the request its inputs
# describe, and the module on shiny::testServer (the summary line, a refusal, the download under
# its name, the map that follows the month only while the page shows, the series of the region).
skip_if_not_installed("shiny")

test_that("a range of months is four selects, read back as two months", {
  ns <- shiny::NS("x")
  html <- as.character(month_range_ui(ns, "202401", "202402", c("2023", "2024")))
  for (id in c("x-from_month", "x-from_year", "x-to_month", "x-to_year")) expect_match(html, sprintf("<select[^>]*id=\"%s\"", id))
  expect_match(html, "class=\"export-range\"", fixed = TRUE); expect_match(html, ">From<", fixed = TRUE); expect_match(html, ">To<", fixed = TRUE)
  expect_match(as.character(month_end_ui(ns, "From", "from", "202402", c("2023", "2024"))), "<option value=\"02\" selected>Feb</option>", fixed = TRUE)
  expect_match(as.character(month_end_ui(ns, "From", "from", "202402", c("2023", "2024"))), "<option value=\"2024\" selected>2024</option>", fixed = TRUE)
  expect_equal(month_range_of(list(from_month = "01", from_year = "2024", to_month = "02", to_year = "2024")), list(from = "202401", to = "202402"))
  expect_null(month_range_of(list(from_month = "01", from_year = "2024", to_month = "02")))   # a select has not reported
  expect_null(month_range_of(list()))
})

test_that("the page offers what the product can give, opens on the year of the last month, and names the whole record on its button", {
  p <- square_product()
  expect_equal(unname(data_page_items(p, netcdf = TRUE)), c("monthly", "values", "samples", "ascii", "netcdf"))
  expect_equal(names(data_page_items(p, netcdf = TRUE))[3], "Samples: the samples in the region")
  q <- p; q$credit <- list(samples = "Toy samples")
  expect_equal(names(data_page_items(q, netcdf = TRUE))[3], "Samples: the Toy samples in the region")   # the samples by the name the product's credit gives them
  expect_equal(unname(data_page_items(p, netcdf = FALSE)), c("monthly", "values", "samples", "ascii"))   # no NetCDF file where ncdf4 is not installed
  expect_equal(unname(data_page_items(mini_product(), netcdf = TRUE)), c("monthly", "values", "samples", "netcdf"))   # no ASCII grids for cells that are not square
  none <- p; none$samples <- NULL
  expect_equal(unname(data_page_items(none, netcdf = TRUE)), c("monthly", "values", "ascii", "netcdf"))
  html <- as.character(mod_data_ui("mini-data", p, netcdf = TRUE))
  expect_match(html, "Data Export: Mini", fixed = TRUE)
  expect_match(html, "<input[^>]*name=\"mini-data-items\"[^>]*value=\"monthly\"[^>]*checked")   # the monthly table ticked when the page opens
  expect_false(grepl("value=\"values\"[^>]*checked", html))
  expect_match(html, "id=\"mini-data-positive\"", fixed = TRUE)
  expect_match(html, "<option value=\"01\" selected>Jan</option>", fixed = TRUE); expect_match(html, "<option value=\"02\" selected>Feb</option>", fixed = TRUE)   # January to February 2024: the year of the last month
  expect_match(html, "class=\"btn btn-outline-secondary btn-sm range-all\" data-prefix=\"mini-data-\" data-from=\"202401\" data-to=\"202402\"", fixed = TRUE)
  expect_match(html, "All months available (Jan 2024 to Feb 2024)", fixed = TRUE)
  # the region (issue #19): the region of a download is the app's, chosen in the sidebar (R/mod_region.R; test-region-module.R has its
  # block, which was this page's in issue #3). The page names it as such and has no region input of its own; its map keeps the overlay,
  # and its wrapper names the region's inputs to the script that draws a region, by the prefix the app gives it
  expect_match(html, "<div class=\"data-label\">Region</div>", fixed = TRUE)
  expect_match(html, "Chosen in the sidebar, under Region: the whole domain, a box or a drawn region, the same as on the Dashboard. A box or a drawn region can be drawn on the map of this page.", fixed = TRUE)
  for (k in c("region", "west", "east", "south", "north", "cells", "tool", "brush", "stroke")) expect_false(grepl(sprintf("\"mini-data-%s\"", k), html, fixed = TRUE), info = k)
  expect_false(grepl("region-undo|region-clear|region-cells-field", html))
  expect_match(html, "class=\"data-map\"[^>]*data-prefix=\"mini-data-\"")
  expect_match(as.character(mod_data_ui("mini-data", p, netcdf = TRUE, region_prefix = "mini-region-")), "class=\"data-map\"[^>]*data-prefix=\"mini-region-\"")
  expect_match(as.character(mod_product_data_ui("mini", p)), "class=\"data-map\"[^>]*data-prefix=\"mini-region-\"")   # in the app: the prefix of the product's region
  expect_equal(region_inputs_prefix("mini"), "mini-region-")
  expect_equal(data_page_state("data:cells")[c("region", "cells_box")], list(region = "cells", cells_box = NULL))
  expect_match(html, "<svg[^>]*id=\"mini-data-overlay\"|id=\"mini-data-overlay\"[^>]*class=\"region-overlay\"")
  expect_match(html, "id=\"mini-data-base-img\"", fixed = TRUE)      # the map: the image module under an id that does not end in "map"
  expect_match(html, "aspect-ratio: 1200 / 1070;", fixed = TRUE)     # the wrapper in the shape of the main panel
  # the README on the page: a table of the columns of each of the four tables and of the region file of a drawn region, the cautions, the provenance
  expect_match(html, "About the files", fixed = TRUE)
  expect_equal(lengths(regmatches(html, gregexpr("<table class=\"table table-sm data-columns\">", html, fixed = TRUE))), 5)
  for (k in c("monthly", "values", "samples", "grid", "region")) for (col in names(data_columns(p, k))) expect_true(grepl(sprintf("<code>%s</code>", col), html, fixed = TRUE), info = paste(k, col))
  expect_match(html, "The region&#39;s cells, in the download of a drawn region|The region's cells, in the download of a drawn region")
  expect_match(html, "<th>Column</th>", fixed = TRUE); expect_match(html, "<th>Description</th>", fixed = TRUE)
  expect_match(html, "the sum of cells/L over the region&#39;s cells, not weighted by area|the sum of cells/L over the region's cells, not weighted by area")
  expect_match(html, "37 columns", fixed = TRUE); expect_match(html, "Before you use the data", fixed = TRUE); expect_match(html, "The maps are model products, not observations", fixed = TRUE)
  expect_match(html, "Provenance", fixed = TRUE); expect_match(html, "Bundle mini_toy", fixed = TRUE)
  expect_equal(lengths(regmatches(as.character(mod_data_ui("mini-data", none)), gregexpr("data-columns\">", as.character(mod_data_ui("mini-data", none)), fixed = TRUE))), 4)   # no samples: four tables
  expect_match(html, "id=\"mini-data-download\"", fixed = TRUE); expect_match(html, "id=\"mini-data-summary\"", fixed = TRUE); expect_match(html, "id=\"mini-data-series\"", fixed = TRUE)
})

test_that("the page's inputs describe a request, and nothing ticked is refused with its reason", {
  p <- square_product(); ends <- list(from_month = "01", from_year = "2024", to_month = "02", to_year = "2024")
  expect_null(data_request(p, list(items = "monthly")))             # the month selects have not reported
  s <- data_request(p, c(ends, list(items = c("values", "monthly"))), netcdf = TRUE)
  expect_true(s$ok); expect_equal(s$items, c("monthly", "values")); expect_equal(s$months, c("202401", "202402")); expect_true(s$zeros)
  expect_equal(s$name, "mini_data_202401-202402.zip"); expect_equal(s$region$region$type, "domain")
  expect_false(data_request(p, c(ends, list(items = "values", positive = TRUE)))$zeros)   # the values above zero only
  none <- data_request(p, ends)
  expect_false(none$ok); expect_equal(none$message, "Nothing to export: choose a table or a grid")
  back <- data_request(p, list(from_month = "02", from_year = "2024", to_month = "01", to_year = "2024", items = "monthly"))
  expect_false(back$ok); expect_equal(back$message, "The last month (Jan 2024) is before the first (Feb 2024)")
  lim <- data_request(p, c(ends, list(items = "values")), limits = export_limits_data(list(export = list(max_rows = 30))))
  expect_false(lim$ok); expect_match(lim$message, "a download holds at most 30")
  expect_true(data_request(p, c(ends, list(items = c("ascii", "netcdf"))), netcdf = TRUE)$ok)
  expect_false(data_request(p, c(ends, list(items = "netcdf")), netcdf = FALSE)$ok)
  b <- data_request(p, c(ends, list(items = "monthly", region = "box", west = -82.9, east = -82.5, south = 26.25, north = 26.5)))   # a box by its four fields
  expect_true(b$ok); expect_equal(b$region$cells, c(8L, 9L, 10L, 14L, 15L, 16L)); expect_equal(b$name, "mini_data_202401-202402_box_82.9W-82.5W_26.25N-26.5N.zip")
  bad <- data_request(p, c(ends, list(items = "monthly", region = "box", west = NA, east = -82.5, south = 26.25, north = 26.5)))            # an empty field
  expect_false(bad$ok); expect_equal(bad$message, "The box needs four numbers, west, east, south and north: west missing or not a number")
  expect_equal(data_request(p, c(ends, list(items = "monthly", region = "domain", west = -82.9, east = -82.5, south = 26.25, north = 26.5)))$region$n_cells, 20)   # the fields are not read for the whole domain
  # the message that draws the region on the map: nothing for the whole domain; for a box its edges, its verdict and its cells
  pr <- list(plt = c(0.1, 0.9, 0.1, 0.9), usr = c(-83, -82.25, 26, 26.625))
  expect_equal(region_message(p, list(region = "domain"), pr, "o")$type, "domain"); expect_null(region_message(p, list(region = "domain"), pr, "o")$mask)
  m <- region_message(p, list(region = "box", west = -82.9, east = -82.5, south = 26.25, north = 26.5), pr, "o")
  expect_equal(m$id, "o"); expect_equal(m$type, "box"); expect_true(m$ok); expect_equal(as.numeric(m$box), c(-82.9, -82.5, 26.25, 26.5))
  expect_equal(which(strsplit(m$mask, "")[[1]] == "1"), c(8L, 9L, 10L, 14L, 15L, 16L)); expect_equal(nchar(m$mask), 30); expect_equal(c(m$ncols, m$nrows), c(6, 5))
  no <- region_message(p, list(region = "box", west = -83, east = -82.9, south = 26, north = 26.625), pr, "o")   # a box on land: drawn as typed, refused, no cells
  expect_false(no$ok); expect_null(no$mask); expect_equal(as.numeric(no$box), c(-83, -82.9, 26, 26.625))
  expect_null(region_message(p, list(region = "box", west = NA, east = -82.9, south = 26, north = 26.625), pr, "o")$box)   # a missing edge: nothing to draw
  # a drawn region (step 6): the page's field, one character per cell, makes the request; the message carries the cells as given and the data cells among them
  mask <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")
  f <- data_request(p, c(ends, list(items = "monthly", region = "cells", cells = mask(c(7, 8, 9)))))
  expect_true(f$ok); expect_equal(f$region$inside, c(7L, 8L, 9L)); expect_equal(f$region$cells, c(8L, 9L)); expect_match(f$name, "^mini_data_202401-202402_cells_[0-9a-f]{8}[.]zip$")
  expect_equal(f$name, sprintf("mini_data_202401-202402_%s.zip", region_tag(region_cells(c(7, 8, 9)))))
  for (nothing in list(list(cells = ""), list()))                    # nothing drawn yet, or the field has not reported
    expect_equal(data_request(p, c(ends, list(items = "monthly", region = "cells"), nothing))$message, "The drawn region holds no cell yet: outline or shade it on the map")
  expect_equal(data_request(p, c(ends, list(items = "monthly", region = "cells", cells = "011")))$message, "The drawn region is not a list of this grid's 30 cells: draw it again")
  expect_equal(data_request(p, c(ends, list(items = "monthly", region = "domain", cells = mask(8))))$region$n_cells, 20)   # the field is not read for the whole domain
  fm <- region_message(p, list(region = "cells", cells = mask(c(7, 8, 9))), pr, "o")
  expect_equal(fm$type, "cells"); expect_true(fm$ok); expect_equal(fm$listed, mask(c(7, 8, 9))); expect_equal(fm$mask, mask(c(8, 9))); expect_null(fm$box)
  land <- region_message(p, list(region = "cells", cells = mask(c(1, 7))), pr, "o")   # land alone: its outline as given, refused, no cells
  expect_false(land$ok); expect_equal(land$listed, mask(c(1, 7))); expect_null(land$mask)
  empty <- region_message(p, list(region = "cells", cells = ""), pr, "o"); expect_false(empty$ok); expect_null(empty$listed); expect_null(empty$mask)
  expect_null(region_message(p, list(region = "cells", cells = "011"), pr, "o")$listed)   # not a list of this grid's cells: nothing to draw
})

test_that("the opening state of the page comes from WFS_PORTAL_OPEN", {
  expect_true(data_page_state("data")$open); expect_true(data_page_state("data:box:-83.5,-82,26.5,28")$open)
  expect_false(data_page_state("")$open); expect_false(data_page_state("export")$open); expect_false(data_page_state("export:data")$open)
  expect_equal(data_nav_value(list(id = "redtide")), "redtide-data")
})

test_that("the Data page says what the download holds, downloads it under its name, and its map follows the month only while the page shows", {
  skip_if_not_installed("png"); skip_if_not_installed("zip")
  p <- square_product()
  root <- file.path(tempdir(), "cache_data_page"); unlink(root, recursive = TRUE); dir.create(root)
  file.copy(file.path(portal_root, "ATTRIBUTION.md"), root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2)); active <- shiny::reactiveVal(FALSE)
  # the app's region, as the module of the sidebar hands it to the page (issue #19): the region as given, and the same resolved
  given <- shiny::reactiveVal(region_domain()); region <- list(given = given, resolved = shiny::reactive(region_resolve(given(), p)))
  mask <- function(cells) region_mask(paste(as.integer(1:30 %in% cells), collapse = ""), 30)   # a drawn region as the browser's field holds it
  shiny::testServer(mod_data_server, args = list(product = p, month = month, site = NULL, root = root, active = active, region = region), {
    session$flushReact()
    msgs <- function() session$userData$panel_msgs
    spec <- session$returned$spec
    expect_null(spec()); expect_equal(output$ok, "no")              # before the page reports its inputs
    expect_true(grepl("base-img-grid$", names(msgs())) |> any())    # the grid of the hover, once
    expect_false(any(grepl("base-img$", names(msgs()))))            # no month yet: the page does not show
    session$setInputs(items = "monthly", from_month = "01", from_year = "2024", to_month = "02", to_year = "2024")
    expect_true(spec()$ok); expect_equal(output$ok, "yes")
    expect_match(output$summary$html, "2 CSV files in one zip: the monthly table and the grid cells of Jan 2024 to Feb 2024, 20 grid cells in the whole domain", fixed = TRUE)
    expect_match(output$summary$html, "class=\"export-summary\"", fixed = TRUE)
    f <- output$download                                            # the download: written under the request's name
    expect_true(file.exists(f)); expect_equal(basename(f), "mini_data_202401-202402.zip")
    expect_setequal(zip::zip_list(f)$filename, c("mini_monthly_202401-202402.csv", "mini_grid.csv", "README.txt"))
    session$setInputs(items = c("monthly", "values", "samples"))
    expect_match(output$summary$html, "4 CSV files in one zip", fixed = TRUE)
    expect_match(output$summary$html, "<div class=\"data-note\">The cell values hold 40 rows (20 cells x 2 months).</div>", fixed = TRUE)   # the sizes under the line
    expect_match(output$summary$html, "<div class=\"data-note\">The samples table holds 7 rows.</div>", fixed = TRUE)
    session$setInputs(positive = TRUE)
    expect_false(spec()$zeros); expect_match(output$summary$html, "The cell values hold 5 rows (the values above zero).", fixed = TRUE)
    g <- output$download
    expect_true("mini_values_202401-202402_positive.csv" %in% zip::zip_list(g)$filename)
    session$setInputs(items = NULL)                                 # nothing ticked: refused, no download offered
    expect_equal(output$ok, "no")
    expect_match(output$summary$html, "export-refused", fixed = TRUE); expect_match(output$summary$html, "Nothing to export: choose a table or a grid", fixed = TRUE)
    expect_error(output$download)
    session$setInputs(items = "monthly", from_month = "02", to_month = "01")   # a reversed range
    expect_match(output$summary$html, "The last month (Jan 2024) is before the first (Feb 2024)", fixed = TRUE)
    session$setInputs(from_month = "01", to_month = "02", items = c("ascii", "monthly"))
    expect_equal(spec()$items, c("monthly", "ascii"))
    expect_match(output$summary$html, "<div class=\"data-note\">The grids hold 6 columns by 5 rows, the region's window.</div>", fixed = TRUE)
    expect_true("ascii/mini_values_202402.asc" %in% zip::zip_list(output$download)$filename)
    direct <- file.path(root, "direct.zip"); export_run_data(p, spec(), direct, root = root)   # the page's download holds the files the command line writes for the same request
    key <- function(z) { l <- zip::zip_list(z); l <- l[order(l$filename), ]; paste(l$filename, l$uncompressed_size, l$crc32) }
    expect_identical(key(output$download), key(direct))
    expect_match(output$series$src, "^data:image/png;base64,")      # the series of the region over the months chosen
    # a drawn region: the summary, the download's name and files, and the message of the overlay follow the region the sidebar gives
    given(mask(c(7, 8, 9))); session$setInputs(items = "monthly")
    expect_match(output$summary$html, "3 CSV files in one zip: the monthly table, the grid cells and the region(&#39;|')s cells of Jan 2024 to Feb 2024, 2 grid cells in the drawn region of 3 cells")
    expect_match(output$summary$html, "1 of its cells lies on land or on water without data: no map value there; the samples taken in it are included.", fixed = TRUE)
    z <- output$download; tag <- region_tag(region_cells(c(7, 8, 9)))
    expect_equal(basename(z), sprintf("mini_data_202401-202402_%s.zip", tag))
    expect_setequal(zip::zip_list(z)$filename, c(sprintf("mini_monthly_202401-202402_%s.csv", tag), sprintf("mini_grid_%s.csv", tag), sprintf("mini_region_%s.csv", tag), "README.txt"))
    over <- function() { m <- msgs(); m[[grep("overlay$", names(m))[1]]] }
    kind <- function() { m <- over(); m[names(m) == "type"][[2]] }   # the region's type: the first `type` of a recorded message is the message's own
    expect_equal(kind(), "cells"); expect_true(over()$ok); expect_equal(which(strsplit(over()$listed, "")[[1]] == "1"), c(7L, 8L, 9L)); expect_equal(which(strsplit(over()$mask, "")[[1]] == "1"), c(8L, 9L))
    given(mask(integer(0))); session$flushReact()                    # the region cleared: refused, no download offered
    expect_equal(output$ok, "no"); expect_match(output$summary$html, "The drawn region holds no cell yet: outline or shade it on the map", fixed = TRUE); expect_false(over()$ok)
    given(region_domain()); session$setInputs(items = c("ascii", "monthly"))
    expect_equal(output$ok, "yes"); expect_equal(kind(), "domain")
    # a box on the module: the summary, the message of the overlay and the download's name; then three regions one after the other, as quick clicks send them: what stays is the last
    given(region_box(-82.9, -82.5, 26.25, 26.5)); session$setInputs(items = "monthly")
    expect_match(output$summary$html, "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N", fixed = TRUE)
    expect_equal(kind(), "box"); expect_true(over()$ok); expect_equal(as.numeric(over()$box), c(-82.9, -82.5, 26.25, 26.5)); expect_equal(which(strsplit(over()$mask, "")[[1]] == "1"), c(8L, 9L, 10L, 14L, 15L, 16L))
    expect_equal(basename(output$download), "mini_data_202401-202402_box_82.9W-82.5W_26.25N-26.5N.zip")
    given(mask(c(8, 9))); session$flushReact(); given(region_domain()); session$flushReact(); given(region_box(-82.75, -82.5, 26.25, 26.5)); session$flushReact()
    expect_equal(kind(), "box"); expect_equal(as.numeric(over()$box), c(-82.75, -82.5, 26.25, 26.5)); expect_equal(which(strsplit(over()$mask, "")[[1]] == "1"), c(9L, 10L, 15L, 16L))
    expect_match(output$summary$html, "4 grid cells in the box 82.75W to 82.5W, 26.25N to 26.5N", fixed = TRUE)
    given(region_domain()); session$flushReact()
    # the map: silent while another page shows, then the month shown, then each month while this page shows
    active(TRUE); session$flushReact()
    img <- function() { m <- msgs(); m[[grep("base-img$", names(m))[1]]] }
    expect_match(img()$src, sprintf("%s/main/202402.png", p$key), fixed = TRUE)
    expect_equal(as.integer(img()$cells), c(8L, 9L, 10L, 14L, 15L))  # with the values of the hover
    month$yrmo("202401"); session$flushReact()
    expect_match(img()$src, "main/202401.png", fixed = TRUE)
    active(FALSE); month$yrmo("202402"); session$flushReact()
    expect_match(img()$src, "main/202401.png", fixed = TRUE)         # the page does not show: the map stays
    active(TRUE); session$flushReact()
    expect_match(img()$src, "main/202402.png", fixed = TRUE)         # shown again: the month the control shows
  })
  unlink(root, recursive = TRUE)
})

test_that("the Data page without a region given is the page of the whole domain", {
  skip_if_not_installed("png")
  p <- square_product()
  root <- file.path(tempdir(), "cache_data_page_whole"); unlink(root, recursive = TRUE); dir.create(root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  shiny::testServer(mod_data_server, args = list(product = p, month = month, site = NULL, root = root), {
    session$setInputs(items = "monthly", from_month = "01", from_year = "2024", to_month = "02", to_year = "2024")
    expect_true(session$returned$spec()$ok); expect_equal(session$returned$spec()$region$region$type, "domain")
    expect_match(output$summary$html, "20 grid cells in the whole domain", fixed = TRUE)
    m <- session$userData$panel_msgs; over <- m[[grep("overlay$", names(m))[1]]]
    expect_equal(over[names(over) == "type"][[2]], "domain"); expect_null(over$mask)   # nothing to draw over its map
  })
  unlink(root, recursive = TRUE)
})

test_that("the app has the Data page in its navbar, with the script of its button, and opens on it when asked", {
  site <- list(title = "T", layout = "auto", speeds_ms = c(500, 200, 100), play_interval_ms = 200)
  page <- htmltools::renderTags(app_ui(site, list(mini = square_product())))$html
  expect_match(page, "data-value=\"mini-data\"", fixed = TRUE)      # the page's value in the navbar
  expect_match(page, ">Data Export</a>", fixed = TRUE); expect_match(page, ">Dashboard</a>", fixed = TRUE)
  expect_true(as.integer(regexpr("data-value=\"mini\"", page, fixed = TRUE)) < as.integer(regexpr("data-value=\"mini-data\"", page, fixed = TRUE)))    # Maps, then Data,
  expect_true(as.integer(regexpr("data-value=\"mini-data\"", page, fixed = TRUE)) < as.integer(regexpr("data-value=\"about\"", page, fixed = TRUE)))   # then About
  expect_match(page, "id=\"mini-data-items\"", fixed = TRUE); expect_match(page, "id=\"mini-data-base-img\"", fixed = TRUE)
  head <- paste(vapply(htmltools::renderTags(app_ui(site, list(mini = square_product())))$dependencies, function(d) paste(unlist(d), collapse = " "), ""), collapse = " ")
  expect_true(grepl("range.js", paste(page, head, as.character(htmltools::renderTags(app_ui(site, list(mini = square_product())))$head)), fixed = TRUE))
  for (js in c("region.js", "draw.js")) expect_true(grepl(js, paste(page, head, as.character(htmltools::renderTags(app_ui(site, list(mini = square_product())))$head)), fixed = TRUE), info = js)   # the region over the map, and the drawn box
  old <- Sys.getenv("WFS_PORTAL_OPEN", unset = NA); Sys.setenv(WFS_PORTAL_OPEN = "data")
  opened <- htmltools::renderTags(app_ui(site, list(mini = square_product())))$html
  if (is.na(old)) Sys.unsetenv("WFS_PORTAL_OPEN") else Sys.setenv(WFS_PORTAL_OPEN = old)
  expect_match(opened, "class=\"tab-pane active\" data-value=\"mini-data\"", fixed = TRUE)   # the Data page is the one shown
  expect_match(page, "class=\"tab-pane active\" data-value=\"mini\"", fixed = TRUE)          # without the hook: the maps, as before
  expect_match(page, "class=\"tab-pane\" data-value=\"mini-data\"", fixed = TRUE)
  two <- htmltools::renderTags(app_ui(site, list(mini = square_product(), other = { o <- square_product(); o$id <- "other"; o$short <- "Other"; o })))$html
  expect_match(two, "data-value=\"mini-data\"", fixed = TRUE); expect_match(two, "data-value=\"other-data\"", fixed = TRUE)   # several products: a menu "Data" of the products
  expect_match(two, "dropdown", fixed = TRUE)
})

test_that("the Data page keeps its state in the browser: the module never updates an input", {
  src <- readLines(file.path(portal_root, "R", "mod_data.R"))
  code <- src[!grepl("^\\s*#", src)]
  expect_false(any(grepl("update[A-Za-z]*Input|updateSelectize|updateCheckbox|updateNumeric|updateText|nav_select|updateTabsetPanel", code)))
  js <- readLines(file.path(portal_root, "www", "range.js"))
  expect_true(any(grepl("dispatchEvent(new Event(\"change\"", js, fixed = TRUE)))   # the button sets the selects in the browser, and they report as any pick does
  draw <- readLines(file.path(portal_root, "www", "draw.js")); draw <- draw[!grepl("^\\s*//", draw)]
  expect_true(any(grepl("dispatchEvent(new Event(\"change\"", draw, fixed = TRUE)))   # a drawn box is written into the four fields in the browser, and they report as typed numbers do
  expect_false(any(grepl("setInputValue|onInputChange|sendInputMessage|addCustomMessageHandler", draw)))   # the script itself sends nothing to the server and takes no message from it
  for (k in c("west", "east", "south", "north")) expect_true(any(grepl(sprintf("\"%s\"", k), draw, fixed = TRUE)), info = k)
  expect_true(any(grepl("field(wrap, \"cells\")", draw, fixed = TRUE)))   # the drawn region is the text of the page's field, written in the browser at the end of a stroke
  for (tool in c("lasso", "brush")) expect_true(any(grepl(sprintf("\"%s\"", tool), draw, fixed = TRUE)), info = tool)
  region <- readLines(file.path(portal_root, "www", "region.js"))
  expect_true(any(grepl("msg.listed", region, fixed = TRUE))); expect_true(any(grepl("region-outline", region, fixed = TRUE)))   # the outline of a drawn region is drawn from the server's message
  expect_false(any(grepl("setInputValue|onInputChange|sendInputMessage", region)))
})
