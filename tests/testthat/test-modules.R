# The Shiny modules on shiny::testServer: the month control (steps, clamps, keys, jumps, the speed
# change keeping the index) and the product composition on the fixture (the panel messages carry the
# key and the month, the thumbnails and their placeholders, the info lines, the series line and the
# pick, the throttled pace).
skip_if_not_installed("shiny")

test_that("the month control steps, clamps, follows the keys and the jumps, and keeps its month across a speed change", {
  m <- sprintf("%d%02d", rep(2023:2024, each = 12), 1:12)
  site <- list(play_interval_ms = 200, speeds_ms = c(500, 200, 100))
  keys <- shiny::reactiveVal(NULL); jump <- shiny::reactiveVal(NULL)
  shiny::testServer(mod_month_server, args = list(months = m, site = site, keys = keys, jump = jump), {
    yrmo <- session$returned$yrmo; index <- session$returned$index
    expect_equal(yrmo(), "202412"); expect_equal(index(), 24)   # opens on the last month
    session$setInputs(idx = 5); expect_equal(yrmo(), "202305")
    session$setInputs(prev = 1); expect_equal(index(), 4)
    session$setInputs(`next` = 1); session$setInputs(`next` = 2); expect_equal(index(), 6)
    session$setInputs(yearnext = 1); expect_equal(index(), 18)      # a year forward
    session$setInputs(yearnext = 2); expect_equal(index(), 24)      # clamps at the last month
    session$setInputs(`next` = 3); expect_equal(index(), 24)
    session$setInputs(yearprev = 1); expect_equal(index(), 12)
    session$setInputs(yearprev = 2); expect_equal(index(), 1)       # clamps at the first month
    session$setInputs(prev = 2); expect_equal(index(), 1)
    keys(list(key = "ArrowRight", t = 1)); session$flushReact(); expect_equal(index(), 2)
    keys(list(key = "ArrowUp", t = 2)); session$flushReact(); expect_equal(index(), 14)
    keys(list(key = "ArrowDown", t = 3)); session$flushReact(); expect_equal(index(), 2)
    keys(list(key = "ArrowLeft", t = 4)); session$flushReact(); expect_equal(index(), 1)
    keys(list(key = "End", t = 5)); session$flushReact(); expect_equal(index(), 24)
    keys(list(key = "Home", t = 6)); session$flushReact(); expect_equal(index(), 1)
    keys(list(key = "End", t = 7)); session$flushReact(); expect_equal(index(), 24)
    expect_match(output$slider$html, "slider-year", fixed = TRUE)    # the year marks under the slider
    expect_match(output$slider$html, "title=\"2023\">'23<", fixed = TRUE)   # written with two digits, the full year as the tooltip
    jump("202306"); session$flushReact(); expect_equal(yrmo(), "202306")
    jump("199001"); session$flushReact(); expect_equal(yrmo(), "202306")   # an unknown month is ignored
    # the browser echoes every slider and year update as an input; play them back as a browser would
    echo <- function() { s <- session$userData$month_sent; for (v in s$idx) session$setInputs(idx = v); for (v in s$year) session$setInputs(year = v) }
    echo(); expect_equal(yrmo(), "202306")                           # the echoes move nothing
    expect_length(session$userData$month_sent$idx, 0); expect_length(session$userData$month_sent$year, 0)
    session$setInputs(year = "2024"); expect_equal(yrmo(), "202401")  # a real pick of a year
    session$setInputs(speed = "500"); expect_equal(index(), 13)
    expect_match(output$label, "January 2024")
  })
})

test_that("echoes of the control's own updates never pass for user actions (the burst bug)", {
  m <- sprintf("%d%02d", rep(2004:2006, each = 12), 1:12)
  site <- list(play_interval_ms = 200, speeds_ms = c(500, 200, 100))
  keys <- shiny::reactiveVal(NULL)
  shiny::testServer(mod_month_server, args = list(months = m, site = site, keys = keys), {
    yrmo <- session$returned$yrmo; index <- session$returned$index
    session$setInputs(idx = 10); expect_equal(yrmo(), "200410")
    expect_equal(session$userData$month_sent$year, "2004")           # the year select was told to show 2004 (it opened on 2006)
    session$setInputs(year = "2004"); expect_equal(yrmo(), "200410")  # and its echo moves nothing
    # a burst of four right-arrow presses crosses into 2005 before any echo returns
    for (t in 1:4) { keys(list(key = "ArrowRight", t = t)); session$flushReact() }
    expect_equal(yrmo(), "200502")
    expect_equal(session$userData$month_sent$idx, 11:14)
    expect_equal(session$userData$month_sent$year, "2005")
    # the echoes now arrive, oldest first: the slider's 11, then the year select's "2005" (an old year
    # once jumped the month back to its January), then 12, 13, 14; the month stays where the user left it
    session$setInputs(idx = 11); expect_equal(yrmo(), "200502")
    session$setInputs(year = "2005"); expect_equal(yrmo(), "200502")
    session$setInputs(idx = 12); session$setInputs(idx = 13); session$setInputs(idx = 14); expect_equal(yrmo(), "200502")
    expect_length(session$userData$month_sent$idx, 0)
    # a user drag of the slider to a value never sent is a user action
    session$setInputs(idx = 3); expect_equal(yrmo(), "200403")
    # the year select changed with that drag (2005 -> 2004): its echo is absorbed, a real pick of 2006 jumps
    expect_equal(session$userData$month_sent$year, "2004")
    session$setInputs(year = "2004"); expect_equal(yrmo(), "200403")
    session$setInputs(year = "2006"); expect_equal(yrmo(), "200601")
  })
})

test_that("the product module drives the panels by messages that carry the key and the month, and follows the month at its pace", {
  skip_if_not_installed("png")
  p <- mini_product(); p$panels <- c(p$panels, "dist")
  root <- file.path(tempdir(), "cache_modules"); unlink(root, recursive = TRUE)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  jump <- shiny::reactiveVal(NULL)
  shiny::testServer(mod_product_server, args = list(product = p, month = month, site = list(preload_all = FALSE), jump = jump, root = root), {
    session$flushReact()
    msgs <- function() session$userData$panel_msgs
    by_suffix <- function(s) { m <- msgs(); m[[grep(paste0(s, "$"), names(m))[1]]] }
    expect_match(by_suffix("map-img")$src, sprintf("%s/main/202402.png", p$key), fixed = TRUE)
    # the main map's hover: the grid once, the month's positive cells with the image, no browser title
    grid <- by_suffix("map-img-grid")
    expect_equal(grid$type, "portal-map-grid"); expect_match(grid$target, "map-img$")
    expect_equal(c(grid$ncols, grid$nrows), c(6, 5)); expect_equal(as.numeric(grid$extent), c(-83, -82, 26, 26.5))
    expect_equal(nchar(grid$domain), 30); expect_equal(grid$domain, paste(as.integer(p$cells$domain), collapse = ""))
    expect_length(grid$plt, 4); expect_length(grid$usr, 4)
    expect_equal(grid$label, "Mini"); expect_equal(grid$units, "cells/L"); expect_equal(grid$na, "Land / NA")
    mm <- by_suffix("map-img")
    expect_equal(as.integer(mm$cells), c(8L, 9L, 10L, 14L, 15L)); expect_equal(as.numeric(mm$vals), c(500, 5000, 50000, 5e5, 5e6)); expect_equal(mm$title, "")
    expect_null(by_suffix("bands-img")$cells); expect_equal(by_suffix("bands-img")$title, "February 2024")   # the other panels keep their titles
    expect_match(by_suffix("bands-img")$src, "hist/202402.png", fixed = TRUE)
    expect_match(by_suffix("dist-img")$src, "dist/202402.png", fixed = TRUE)
    expect_match(by_suffix("samples-img")$src, "samples/202402.png", fixed = TRUE)
    th <- lapply(1:4, function(j) by_suffix(paste0("thumbs-t", j)))
    expect_match(th[[2]]$src, "thumb/202401.png", fixed = TRUE); expect_equal(th[[2]]$yrmo, "202401"); expect_false(th[[2]]$none)
    expect_equal(sum(vapply(th, function(x) x$none, logical(1))), 3)   # two months back and the two ahead of the last month
    expect_true(all(vapply(th[c(1, 3, 4)], function(x) grepl("thumb/none.png", x$src, fixed = TRUE), logical(1))))
    info <- output[["info-box"]]$html
    expect_match(info, "Clipping method:", fixed = TRUE)
    expect_match(info, "Nearshore hull fill:", fixed = TRUE)
    s <- by_suffix("series-wrap")
    expect_match(s$src, "series_exposure.png", fixed = TRUE)
    expect_equal(s$n, 2); expect_true(s$left > 0 && s$left < 100 && s$height > 0)
    expect_equal(s$title, "")   # the hover tip replaces the browser's title
    expect_equal(as.character(s$tips), c("2024-01 | 0 cells/L", "2024-02 | 5,560,000 cells/L"))   # the exposure to three significant figures, as the count box
    # the panels follow the month at most ten times a second: a change inside the window waits for it
    month$yrmo("202401"); session$flushReact()
    session$elapse(150); session$flushReact()
    expect_match(by_suffix("map-img")$src, "main/202401.png", fixed = TRUE)
    expect_length(by_suffix("map-img")$cells, 0)   # the zero month: no positive cell
    s2 <- by_suffix("series-wrap")
    expect_true(s2$left < s$left); expect_null(s2$tips)   # a month change moves the line and sends no tips again
    session$setInputs(`series-metric` = "n_ge10k"); session$flushReact()
    expect_match(by_suffix("series-wrap")$src, "series_n_ge10k.png", fixed = TRUE)
    expect_equal(as.character(by_suffix("series-wrap")$tips), c("2024-01 | 0 grid cells", "2024-02 | 3 grid cells"))   # a new metric brings its tips
    session$setInputs(`series-pick` = 2); session$flushReact()      # a pick on the plot asks the month control to jump
    expect_equal(jump(), "202402")
    session$setInputs(`series-pick` = 9); session$flushReact()      # beyond the months: ignored
    expect_equal(jump(), "202402")
    session$setInputs(`thumbs-click` = "202401"); session$flushReact()
    expect_equal(jump(), "202401")
  })
  unlink(root, recursive = TRUE)
})

test_that("the panel messages blank a month the product lacks", {
  p <- mini_product()
  msg <- image_message(p, "main", "199001", "x-img")
  expect_equal(msg$src, BLANK_IMG); expect_equal(msg$alt, "no month")
  msg <- image_message(p, "main", "199001", "x-img", hover = TRUE)
  expect_equal(msg$src, BLANK_IMG); expect_equal(msg$title, ""); expect_length(msg$cells, 0); expect_length(msg$vals, 0)
  th <- thumb_messages(p, "199001", function(x) x)
  expect_true(all(vapply(th, function(x) x$none, logical(1))))
  s <- series_message(p, list(), "exposure", "202402", "w")
  expect_equal(s$src, BLANK_IMG)
})

test_that("the page carries the title, the month control, the product panels and the footer", {
  p <- mini_product()
  site <- list(title = "Mini Portal", products = "mini", play_interval_ms = 200, speeds_ms = c(500, 200, 100), preload_all = FALSE)
  ui <- app_ui(site, list(mini = p))
  r <- htmltools::renderTags(ui)
  expect_match(r$head, "portal.css", fixed = TRUE)
  expect_match(r$head, "keys.js", fixed = TRUE)
  expect_match(r$head, "panels.js", fixed = TRUE)
  expect_match(r$head, "series.js", fixed = TRUE)
  expect_match(r$head, "hover.js", fixed = TRUE)
  expect_match(r$html, "Mini Portal", fixed = TRUE)
  expect_match(r$html, "month-label", fixed = TRUE)
  expect_match(r$html, "Jump to year", fixed = TRUE)
  expect_match(r$html, "mini-series-metric", fixed = TRUE)
  expect_match(r$html, "Time series", fixed = TRUE)
  expect_match(r$html, "id=\"mini-map-img\"", fixed = TRUE)
  expect_match(r$html, "id=\"mini-thumbs-t4\"", fixed = TRUE)
  expect_match(r$html, "id=\"mini-series-wrap\"", fixed = TRUE)
  expect_match(r$html, sprintf("render %s", p$key), fixed = TRUE)
  expect_match(r$html, "Karenia brevis", fixed = TRUE)   # the About panel
  expect_match(r$html, sprintf("render key %s", p$key), fixed = TRUE)
  expect_equal(union_months(list(p, p)), p$viewer_months)
})

test_that("the palette switch moves the map, the thumbnails and the value histogram to the other palette's folder, and only those", {
  skip_if_not_installed("png")
  p <- mini_product_palettes(); r <- with_palette(p, "red")
  root <- file.path(tempdir(), "cache_modules_palettes"); unlink(root, recursive = TRUE)
  prerender_product(p, root = root, quiet = TRUE); prerender_product(r, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  shiny::testServer(mod_product_server, args = list(product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root), {
    session$flushReact()
    by_suffix <- function(s) { m <- session$userData$panel_msgs; m[[grep(paste0(s, "$"), names(m))[1]]] }
    src <- function(s) by_suffix(s)$src
    expect_match(src("map-img"), sprintf("%s/main/202402.png", p$key), fixed = TRUE)
    session$setInputs(palette_alt = TRUE); session$flushReact()
    expect_match(src("map-img"), sprintf("%s/main/202402.png", r$key), fixed = TRUE)
    expect_match(src("dist-img"), sprintf("%s/dist/202402.png", r$key), fixed = TRUE)
    expect_match(src("thumbs-t2"), sprintf("%s/thumb/202401.png", r$key), fixed = TRUE)
    expect_match(src("thumbs-t1"), sprintf("%s/thumb/none.png", r$key), fixed = TRUE)
    expect_match(src("bands-img"), sprintf("%s/hist/202402.png", p$key), fixed = TRUE)       # the class histogram, the samples and the series stay
    expect_match(src("samples-img"), sprintf("%s/samples/202402.png", p$key), fixed = TRUE)
    expect_match(src("series-wrap"), sprintf("%s/series_exposure.png", p$key), fixed = TRUE)
    expect_equal(as.numeric(by_suffix("map-img")$vals), c(500, 5000, 50000, 5e5, 5e6))        # the hover's values do not change
    session$setInputs(palette_alt = FALSE); session$flushReact()
    expect_match(src("map-img"), sprintf("%s/main/202402.png", p$key), fixed = TRUE)
  })
})

test_that("the sidebar offers the palette toggle only to a product with a second palette, above the month control", {
  expect_null(mod_product_palette_ui("mini", mini_product()))
  expect_false(grepl("palette_alt", as.character(htmltools::tagList(mod_product_sidebar_ui("mini", mini_product_palettes()))), fixed = TRUE))
  page <- htmltools::renderTags(app_ui(list(title = "T", layout = "auto", speeds_ms = c(500, 200, 100), play_interval_ms = 200), list(mini = mini_product_palettes())))$html
  expect_true(as.integer(regexpr("mini-palette_alt", page, fixed = TRUE)) > 0)
  at_page <- function(s) as.integer(regexpr(s, page, fixed = TRUE))
  expect_true(at_page("class=\"month-buttons\"") < at_page("mini-palette_alt") && at_page("mini-palette_alt") < at_page("id=\"month-speed\""))   # the toggle under the month buttons, above the play speed (Holden, 24 Nov 2026)
  expect_true(as.integer(regexpr("month-help", page, fixed = TRUE)) > as.integer(regexpr("mini-series-metric", page, fixed = TRUE)))   # the keys hint last, under the time series control
  expect_true(at_page("id=\"month-year\"") < at_page("mini-region-region") && at_page("mini-region-region") < at_page("mini-series-metric"))   # the app's region between the year select and the series (issue #19)
  expect_equal(lengths(regmatches(page, gregexpr("name=\"mini-region-region\"", page, fixed = TRUE))), 3)   # one block for the app: its three choices once in the page
  expect_false(grepl("month-help", as.character(htmltools::tagList(mod_month_ui("month", c("202401", "202402"), list(speeds_ms = c(500, 200, 100), play_interval_ms = 200)))), fixed = TRUE))
  html2 <- as.character(mod_product_palette_ui("mini", mini_product_palettes()))
  expect_match(html2, "mini-palette_alt", fixed = TRUE)
  expect_match(html2, "palette-side-default\">ROYGB<", fixed = TRUE); expect_match(html2, "palette-side-alt\">Red<", fixed = TRUE)   # a palette named on each side of the toggle
  at <- function(s) as.integer(regexpr(s, html2, fixed = TRUE))
  expect_true(at(">ROYGB<") < at("<input id=\"mini-palette_alt\"") && at("<input id=\"mini-palette_alt\"") < at(">Red<"))   # the default on the left, where the toggle starts
  expect_equal(palette_shown(mini_product_palettes(), list(palette_alt = TRUE)), "red")
  expect_equal(palette_shown(mini_product_palettes(), list(palette_alt = NULL)), "rainbow")
  expect_equal(palette_shown(mini_product(), list(palette_alt = TRUE)), "default")
})
