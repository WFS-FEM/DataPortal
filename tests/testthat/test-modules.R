# The Shiny modules on shiny::testServer: the month control (steps, clamps, keys, jumps, the speed
# change keeping the index) and the product composition on the fixture (the image URLs carry the key
# and the month, the thumbnails and their placeholders, the info lines, the series line).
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
    jump("202306"); session$flushReact(); expect_equal(yrmo(), "202306")
    jump("199001"); session$flushReact(); expect_equal(yrmo(), "202306")   # an unknown month is ignored
    session$setInputs(year = "2024"); expect_equal(yrmo(), "202401")
    session$setInputs(speed = "500"); expect_equal(index(), 13)
    expect_match(output$label, "January 2024")
  })
})

test_that("the product module composes the panels from the cache URLs and follows the month", {
  skip_if_not_installed("png")
  p <- mini_product(); p$panels <- c(p$panels, "dist")
  root <- file.path(tempdir(), "cache_modules"); unlink(root, recursive = TRUE)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  jump <- shiny::reactiveVal(NULL)
  shiny::testServer(mod_product_server, args = list(product = p, month = month, site = list(preload_all = FALSE), jump = jump, root = root), {
    session$flushReact()
    expect_match(output[["map-img"]]$html, sprintf("%s/main/202402.png", p$key), fixed = TRUE)
    expect_match(output[["bands-img"]]$html, "hist/202402.png", fixed = TRUE)
    expect_match(output[["dist-img"]]$html, "dist/202402.png", fixed = TRUE)
    expect_match(output[["samples-img"]]$html, "samples/202402.png", fixed = TRUE)
    th <- output[["thumbs-grid"]]$html
    expect_match(th, "thumb/202401.png", fixed = TRUE)
    expect_equal(lengths(regmatches(th, gregexpr("thumb/none.png", th, fixed = TRUE))), 3)   # two months back and the two ahead of the last month
    expect_match(th, "2 mo. prior", fixed = TRUE)
    info <- output[["info-box"]]$html
    expect_match(info, "Clipping method:", fixed = TRUE)
    expect_match(info, "Nearshore hull fill:", fixed = TRUE)
    s <- output[["series-plot"]]$html
    expect_match(s, "series_exposure.png", fixed = TRUE)
    expect_match(s, "month-line", fixed = TRUE)
    month$yrmo("202401"); session$flushReact()
    expect_match(output[["map-img"]]$html, "main/202401.png", fixed = TRUE)
    expect_match(output[["series-plot"]]$html, "red line marks Jan 2024", fixed = TRUE)
    session$setInputs(`series-metric` = "n_ge10k"); session$flushReact()
    expect_match(output[["series-plot"]]$html, "series_n_ge10k.png", fixed = TRUE)
    expect_match(output[["series-plot"]]$html, "data-input=\"[^\"]*series-pick\"")   # the module's own input, namespaced
    session$setInputs(`series-pick` = 2); session$flushReact()      # a pick on the plot asks the month control to jump
    expect_equal(jump(), "202402")
    session$setInputs(`series-pick` = 9); session$flushReact()      # beyond the months: ignored
    expect_equal(jump(), "202402")
  })
  unlink(root, recursive = TRUE)
})

test_that("the page carries the title, the month control, the product panels and the footer", {
  p <- mini_product()
  site <- list(title = "Mini Portal", products = "mini", play_interval_ms = 200, speeds_ms = c(500, 200, 100), preload_all = FALSE)
  ui <- app_ui(site, list(mini = p))
  r <- htmltools::renderTags(ui)
  expect_match(r$head, "portal.css", fixed = TRUE)
  expect_match(r$head, "keys.js", fixed = TRUE)
  expect_match(r$html, "Mini Portal", fixed = TRUE)
  expect_match(r$html, "month-label", fixed = TRUE)
  expect_match(r$html, "Jump to year", fixed = TRUE)
  expect_match(r$html, "mini-series-metric", fixed = TRUE)
  expect_match(r$html, "Time series", fixed = TRUE)
  expect_match(r$head, "series.js", fixed = TRUE)
  expect_match(r$html, sprintf("render %s", p$key), fixed = TRUE)
  expect_match(r$html, "Karenia brevis", fixed = TRUE)   # the About panel
  expect_match(r$html, sprintf("render key %s", p$key), fixed = TRUE)
  expect_equal(union_months(list(p, p)), p$viewer_months)
})
