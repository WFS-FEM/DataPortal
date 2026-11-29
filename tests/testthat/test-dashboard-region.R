# The region on the Dashboard (issue #19, from step 2): the Dashboard's map as a map of the region
# (its wrapper, the box the overlay lies in, the line of the sidebar that reads the pointer), the
# message that draws the region over it and when it is sent (nothing for a session that keeps the
# whole domain; only while the Dashboard shows; never the same message twice), and the scripts as
# text (the fitted box, the pile of Undo on the field of the cells, the readout a map names).
skip_if_not_installed("shiny")

mask30 <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")

test_that("the Dashboard's map is a map of the region: its wrapper names the region's inputs and its readout, and the overlay lies in a box of its own", {
  p <- square_product(); sz <- p$style$sizes$main
  html <- as.character(mod_product_ui("mini", p))
  # the cell of the grid is the wrapper: the class the scripts look for, the prefix of the region's inputs, the picture's shape, and no line
  # that reads the pointer's place ("none": the map's hover tip gives it; Holden, 28 Nov 2026)
  expect_match(html, sprintf("<div class=\"dash-map data-map\" data-prefix=\"mini-region-\" data-w=\"%s\" data-h=\"%s\" data-readout=\"none\">", sz$w, sz$h), fixed = TRUE)
  # the image first and as it was, then the box with the overlay and the region's count box, not shown (step 3): the image stays the wrapper's first image, the one the scripts read the grid from
  expect_match(html, "data-readout=\"none\">\\s*<img id=\"mini-map-img\" class=\"panel-img panel-main\" src=\"[^\"]*\" alt=\"\" draggable=\"false\"/>\\s*<div class=\"map-fit\">\\s*<svg id=\"mini-map-overlay\" class=\"region-overlay\" viewBox=\"0 0 1 1\" preserveAspectRatio=\"none\" aria-hidden=\"true\"></svg>\\s*<div id=\"mini-map-count\" class=\"map-count\" hidden></div>\\s*</div>\\s*</div>")
  expect_equal(lengths(regmatches(html, gregexpr("region-overlay", html, fixed = TRUE))), 1L)
  expect_equal(lengths(regmatches(html, gregexpr("<img id=\"mini-map-img\"", html, fixed = TRUE))), 1L)
  expect_equal(region_inputs_prefix("mini"), "mini-region-")
  # the Data Export page's map names the same inputs, and has an overlay of its own
  page <- as.character(mod_product_data_ui("mini", p))
  expect_match(page, "class=\"data-map\"[^>]*data-prefix=\"mini-region-\""); expect_match(page, "<svg id=\"mini-data-overlay\" class=\"region-overlay\"", fixed = TRUE)
  expect_false(grepl("data-readout", page, fixed = TRUE)); expect_false(grepl("map-fit", page, fixed = TRUE))   # that map's wrapper has the picture's shape, and its readout is the line under it
  # a product without a map panel has a plain cell
  q <- p; q$panels <- setdiff(p$panels, "map")
  bare <- as.character(mod_product_ui("mini", q))
  expect_match(bare, "<div class=\"dash-map\"></div>", fixed = TRUE); expect_false(grepl("region-overlay", bare, fixed = TRUE))
  # the sidebar's block has no line that says to point at the map
  block <- as.character(mod_region_ui("mini-region", p))
  expect_false(grepl("readout", block, fixed = TRUE)); expect_false(grepl("Point at the map", block, fixed = TRUE))
})

test_that("the map's hover tip gives the cell's value and the place under the pointer, and says the box under a drag where a map has no line for it", {
  www <- function(f) { x <- readLines(file.path(portal_root, "www", f), warn = FALSE); x[!grepl("^\\s*//", x)] }
  has <- function(x, s) any(grepl(s, x, fixed = TRUE))
  hover <- www("hover.js")
  # "584,321 cells/L | -82.91 long, 27.40 lat": the value in its units, then the pointer's own longitude and latitude to two decimals; the same after the off-domain text
  expect_true(has(hover, "var place = \" | \" + lon.toFixed(2) + \" long, \" + lat.toFixed(2) + \" lat\";"))
  expect_true(has(hover, "return g.na + place;")); expect_true(has(hover, "return fmt(v === undefined ? 0 : v) + \" \" + g.units + place;"))
  expect_false(has(hover, "g.label + \": \""))                                   # the product's name no longer leads the tip
  expect_true(has(hover, "say: function (text, x, y)"))
  # a map without a line: the wrapper says so, the region's script makes none, and the drawing script says the box in the tip and takes it away at the end of the stroke
  region <- www("region.js")
  expect_true(has(region, "wrap.dataset.readout === \"none\" ? null : document.getElementById(wrap.dataset.readout)")); expect_true(has(region, "if (!readout && !wrap.dataset.readout)"))
  draw <- www("draw.js")
  expect_true(has(draw, "else if (window.PortalTip && window.PortalTip.say) { window.PortalTip.say(text, d.px, d.py); d.tip = true; }"))
  expect_true(has(draw, "if (d && d.tip && window.PortalTip) window.PortalTip.hide();"))
  css <- readLines(file.path(portal_root, "www", "portal.css"), warn = FALSE)
  expect_false(has(css, "region-readout-side")); expect_false(has(css, ":has("))
})

test_that("the region is drawn over the Dashboard's map with the message of the Data page's, and a session that keeps the whole domain is sent none", {
  skip_if_not_installed("png")
  p <- square_product()
  root <- file.path(tempdir(), "cache_dashboard_region"); unlink(root, recursive = TRUE); dir.create(root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root), {
    session$flushReact()
    dash <- function() session$userData$panel_msgs[["mini-map-overlay"]]
    data <- function() session$userData$panel_msgs[["mini-data-overlay"]]
    forget <- function() session$userData$panel_msgs[["mini-map-overlay"]] <- NULL   # so that a message sent again would show
    kind <- function(m) m[names(m) == "type"][[2]]                                    # the region's type: the first `type` of a recorded message is the message's own
    same <- function() { a <- dash(); b <- data(); a$id <- b$id <- NULL; identical(a, b) }
    # the whole domain: the Data page's map is told (it always was), the Dashboard's is not, at the start or at a month change
    expect_null(dash()); expect_equal(kind(data()), "domain")
    month$yrmo("202401"); session$flushReact(); session$elapse(150); session$flushReact()
    session$setInputs(`region-tool` = "brush", `region-stroke` = "erase")
    expect_null(dash())
    # a box: the same message on both maps, each under its overlay's id
    session$setInputs(`region-region` = "box", `region-west` = -82.9, `region-east` = -82.5, `region-south` = 26.25, `region-north` = 26.5)
    expect_equal(dash()$id, "mini-map-overlay"); expect_equal(dash()[[1]], "portal-region"); expect_equal(kind(dash()), "box")
    expect_equal(as.numeric(dash()$box), c(-82.9, -82.5, 26.25, 26.5)); expect_true(dash()$ok)
    expect_equal(which(strsplit(dash()$mask, "")[[1]] == "1"), c(8L, 9L, 10L, 14L, 15L, 16L))
    expect_equal(as.numeric(dash()$plt), as.numeric(map_region(p, root)$plt)); expect_equal(as.numeric(dash()$usr), as.numeric(map_region(p, root)$usr))
    expect_true(same())
    # a month change and a tool's setting do not send it again
    forget(); month$yrmo("202402"); session$flushReact(); session$elapse(150); session$flushReact()
    session$setInputs(`region-brush` = "5")
    expect_null(dash())
    # a drawn region, with a land cell among its cells; then emptied, which is refused and still drawn as told
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(7, 8, 9)))
    expect_equal(kind(dash()), "cells"); expect_equal(dash()$listed, mask30(c(7, 8, 9))); expect_true(dash()$ok); expect_true(same())
    session$setInputs(`region-cells` = "")
    expect_equal(kind(dash()), "cells"); expect_false(dash()$ok); expect_null(dash()$mask); expect_true(same())
    # three regions one after the other, as quick clicks send them, leave the last
    session$setInputs(`region-cells` = mask30(c(14, 15)), `region-region` = "cells")
    session$setInputs(`region-region` = "domain")
    session$setInputs(`region-region` = "box", `region-west` = -82.75)
    expect_equal(kind(dash()), "box"); expect_equal(as.numeric(dash()$box), c(-82.75, -82.5, 26.25, 26.5)); expect_true(same())
    # back to the whole domain: the overlay is told once, to be emptied, and then no more
    session$setInputs(`region-region` = "domain")
    expect_equal(kind(dash()), "domain"); expect_null(dash()$mask); expect_null(dash()$box); expect_true(same())
    forget(); month$yrmo("202401"); session$flushReact(); session$elapse(150); session$flushReact()
    expect_null(dash())
  })
  unlink(root, recursive = TRUE)
})

test_that("the Dashboard's map is told its region while the Dashboard shows, and on the way back when the region changed on another page", {
  skip_if_not_installed("png")
  p <- square_product()
  root <- file.path(tempdir(), "cache_dashboard_region_nav"); unlink(root, recursive = TRUE); dir.create(root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  nav <- shiny::reactiveVal(NULL)   # the page the navbar shows; nothing before the browser has reported
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root, nav = nav), {
    session$flushReact()
    dash <- function() session$userData$panel_msgs[["mini-map-overlay"]]
    data <- function() session$userData$panel_msgs[["mini-data-overlay"]]
    forget <- function() session$userData$panel_msgs[["mini-map-overlay"]] <- NULL
    kind <- function(m) m[names(m) == "type"][[2]]
    go <- function(page) { nav(page); session$flushReact() }
    go("mini"); expect_null(dash())
    # on the Data Export page a box is drawn on that page's map alone: a stroke there costs what it cost
    go(data_nav_value(p))
    session$setInputs(`region-region` = "box", `region-west` = -82.9, `region-east` = -82.5, `region-south` = 26.25, `region-north` = 26.5)
    expect_equal(kind(data()), "box"); expect_null(dash())
    session$setInputs(`region-west` = -82.75)
    expect_null(dash())
    # back on the Dashboard: its map is told the region as it now stands, once
    go("mini")
    expect_equal(kind(dash()), "box"); expect_equal(as.numeric(dash()$box), c(-82.75, -82.5, 26.25, 26.5))
    forget(); go("about"); go("mini"); go(data_nav_value(p)); go("mini")
    expect_null(dash())                                              # the same region: nothing sent again
    # a region changed on the Dashboard is drawn at once
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(7, 8, 9)))
    expect_equal(kind(dash()), "cells")
    # back to the whole domain on another page: the Dashboard's map is emptied on the way back
    go("about"); forget()
    session$setInputs(`region-region` = "domain")
    expect_null(dash())
    go("mini")
    expect_equal(kind(dash()), "domain")
  })
  unlink(root, recursive = TRUE)
})

test_that("the scripts of the region serve two maps: the fitted box, one pile for Undo, the readout a map names, and no input set by a script", {
  www <- function(f) { x <- readLines(file.path(portal_root, "www", f), warn = FALSE); x[!grepl("^\\s*//", x)] }
  has <- function(x, s) any(grepl(s, x, fixed = TRUE))
  # the page loads the script that fits the box, after the two it serves
  head <- as.character(htmltools::renderTags(app_ui(list(title = "T", layout = "landscape", speeds_ms = c(500, 200, 100), play_interval_ms = 200), list(mini = square_product())))$head)
  for (js in c("region.js", "draw.js", "regionview.js")) expect_match(head, js, fixed = TRUE, info = js)
  expect_lt(regexpr("draw.js", head, fixed = TRUE), regexpr("regionview.js", head, fixed = TRUE))
  # www/regionview.js: the box on the picture, from the wrapper's shape and the image's own object-position; it sends nothing and sets no input,
  # and takes one message, the region's count box (step 3; test-region-view.R)
  fit <- www("regionview.js")
  for (s in c("dataset.w", "dataset.h", ".map-fit", "objectPosition", "ResizeObserver", "--map-px")) expect_true(has(fit, s), info = s)
  expect_false(any(grepl("setInputValue|onInputChange|sendInputMessage|dispatchEvent", fit)))
  expect_equal(sum(grepl("addCustomMessageHandler", fit, fixed = TRUE)), 1L); expect_true(has(fit, "Shiny.addCustomMessageHandler(\"portal-count\""))
  # www/draw.js: the pile of Undo is the field's, so two maps share it; the box under a drag goes to the readout the map names; a choice made with a pointer gives the focus back
  draw <- www("draw.js")
  expect_true(has(draw, "el._undo")); expect_false(has(draw, "wrap._undo"))
  expect_true(has(draw, "document.getElementById(b.dataset.prefix + \"cells\")"))
  expect_true(has(draw, "window.PortalRegion.readout(d.wrap)")); expect_false(has(draw, "nextElementSibling"))
  expect_true(has(draw, ".region-block input[type=radio]")); expect_true(has(draw, "t.blur()"))
  expect_true(has(draw, "[\"pointerdown\", \"pointerup\"]"))   # the release counts as the press does: a button held long still gives the focus back
  expect_false(any(grepl("setInputValue|onInputChange|sendInputMessage|addCustomMessageHandler", draw)))
  # www/region.js: the readout a wrapper names, else the line under the map; the numbers of the graticule beside the overlay
  region <- www("region.js")
  expect_true(has(region, "wrap.dataset.readout")); expect_true(has(region, "document.getElementById(wrap.dataset.readout)"))   # or none, for a wrapper that says "none" (the Dashboard's map)
  expect_true(has(region, "svg.closest(\".data-map\")")); expect_true(has(region, "box.appendChild(labels)"))
  expect_true(has(region, "window.PortalRegion = { readout: readoutOf }"))
  expect_false(any(grepl("setInputValue|onInputChange|sendInputMessage", region)))
  # the server sets no input for the region on the Dashboard either
  src <- readLines(file.path(portal_root, "R", "mod_product.R")); code <- src[!grepl("^\\s*#", src)]
  expect_false(any(grepl("update[A-Za-z]*Input|updateSelectize|updateCheckbox|updateNumeric|updateText|nav_select|updateTabsetPanel", code)))
  # the stylesheet: the box takes no pointer, so the image under it keeps its hover and takes the strokes; the image's own rule is as it was
  css <- readLines(file.path(portal_root, "www", "portal.css"), warn = FALSE)
  expect_true(has(css, ".map-fit { position: absolute; left: 0; top: 0; width: 0; height: 0; pointer-events: none; }"))
  expect_true(has(css, ".panel-img { width: 100%; height: 100%; object-fit: contain; object-position: top center; display: block; }"))
  expect_true(has(css, ".dash-map { grid-column: 1 / 3; grid-row: 1; }"))
})
