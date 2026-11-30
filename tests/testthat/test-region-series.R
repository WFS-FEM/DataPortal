# The region's series on the Dashboard (issue #19, step 4): the title, the picture against the whole
# domain's series, the session's store (a folder per region, one change late, gone with the
# session), the series as the app shows it (drawn once per region and metric), the message and the
# hover tips with the region's numbers, and the product's module on shiny::testServer (the whole
# domain's series as before; the region's picture, line and tips following the region, the metric
# and the month; nothing drawn while another page shows).
skip_if_not_installed("shiny")

mask30 <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")
test_box <- function(p) region_resolve(region_box(-82.9, -82.5, 26.25, 26.5), p)   # the data cells 8, 9, 10, 14, 15, 16 of the fixture
fake_session <- function() { e <- new.env(); e$ended <- list(); list(onSessionEnded = function(f) e$ended[[length(e$ended) + 1]] <- f, end = function() for (f in e$ended) f()) }
shot_series <- function(p, expr) {
  sz <- panel_size(p, "series"); f <- tempfile(fileext = ".png"); on.exit(unlink(f))
  render_png(f, sz$w, sz$h, sz$res, { par(mar = PANEL_MAR$series); expr })
  png::readPNG(f)
}

test_that("the title of a region's series names the metric and the region", {
  p <- square_product(); v <- region_view(p, test_box(p))
  f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))
  labels <- vapply(names(p$style$series$metrics), function(m) p$style$series$metrics[[m]]$label, "")
  for (m in names(labels)) expect_equal(region_series_title(p, v, m), sprintf("%s in the box 82.9W to 82.5W, 26.25N to 26.5N", sub(",.*$", "", labels[[m]])), info = m)
  # what the default metric's label says of the whole domain, after its comma, is left out
  expect_equal(region_series_title(p, v, p$style$series$default), "Total exposure in the box 82.9W to 82.5W, 26.25N to 26.5N")
  expect_equal(region_series_title(p, f, "n_ge10k"), "Grid cells at or above 10k cells/L in the drawn region of 3 cells")
  # the sidebar's control names the metrics by the same short names, for the whole domain and a region alike (Holden, 29 Nov 2026);
  # the title of the whole domain's series keeps the whole label
  expect_equal(series_metric_name(p, "exposure"), "Total exposure"); expect_equal(series_metric_name(p, "km2_ge10k"), "Area at or above 10k cells/L")
  ui <- as.character(mod_series_controls_ui("mini-series", p))
  for (m in names(labels)) expect_match(ui, sprintf("<option value=\"%s\"[^>]*>%s</option>", m, sub(",.*$", "", labels[[m]])), info = m)
  expect_false(grepl("summed over the Gulf domain", ui, fixed = TRUE))
  expect_equal(labels[["exposure"]], "Total exposure, summed over the Gulf domain")
  expect_match(series_message(p, list(exposure = list(x0 = 0.1, x1 = 0.9, y0 = 0.2, y1 = 0.8, n = 2)), "exposure", "202402", "w")$alt, "^Total exposure, summed over the Gulf domain;")
})

test_that("the picture of a region's series is the whole domain's series function with the region's numbers and title", {
  skip_if_not_installed("png")
  p <- square_product(); st <- p$style; vm <- p$viewer_months
  whole_geom <- NULL
  whole <- shot_series(p, whole_geom <- draw_series(p$summary, p$months, st, metric = "exposure", viewer_months = vm, at = NULL))
  # a box that spans the grid has the whole domain's numbers: its picture is the whole domain's below the title,
  # with the same geometry, and differs in the title's rows alone
  all <- region_view(p, region_resolve(region_box(-83, -82.25, 26, 26.625), p))
  geom <- NULL
  pic <- shot_series(p, geom <- draw_view_series(p, all, "exposure"))
  expect_equal(geom, whole_geom)
  top <- floor((1 - whole_geom$y1) * dim(pic)[1])                     # the rows above the plot region: the title's
  expect_identical(pic[-seq_len(top), , ], whole[-seq_len(top), , ]); expect_false(identical(pic[seq_len(top), , ], whole[seq_len(top), , ]))
  # a region that holds part of the bloom: another line, the same frame (the axis' numbers may differ, the months do not)
  v <- region_view(p, region_resolve(region_mask(mask30(c(8, 9)), 30), p))
  part <- shot_series(p, geom <- draw_view_series(p, v, "exposure"))
  expect_equal(geom[c("x0", "x1", "n")], whole_geom[c("x0", "x1", "n")]); expect_false(identical(part[-seq_len(top), , ], whole[-seq_len(top), , ]))
  # the picture is drawn from the view's column: the same picture from the summary with that column put in by hand
  S <- p$summary[match(vm, p$summary$yrmo), ]; S$exposure <- colSums(p$values[c(8, 9), vm, drop = FALSE])
  by_hand <- shot_series(p, { draw_series(S, p$months[match(vm, p$months$yrmo), ], st, metric = "exposure", viewer_months = vm, at = NULL, title = FALSE)
                              mtext("Total exposure in the drawn region of 2 cells", side = 3, line = 0.6, cex = st$text$cex_main, font = 2) })
  expect_identical(part, by_hand)
  # a series that is zero in every month stands on an axis from 0 to 1; a series with a value keeps the axis of before
  z <- v; z$table$n_ge10k <- 0L
  usr <- NULL
  invisible(shot_series(p, { draw_view_series(p, z, "n_ge10k"); usr <- par("usr") }))
  expect_equal(usr[3:4], c(-0.04, 1.04))
  invisible(shot_series(p, { draw_series(p$summary, p$months, st, metric = "exposure", viewer_months = vm, at = NULL); usr <- par("usr") }))
  y <- p$summary$exposure[match(vm, p$summary$yrmo)] / st$series$metrics$exposure$divisor
  expect_equal(usr[3:4], range(y) + c(-0.04, 0.04) * diff(range(y)))
})

test_that("the session's store keeps a folder per region, deletes it one change late, and goes with the session", {
  p <- square_product(); root <- tempfile("store"); s <- fake_session()
  store <- region_store(s, root)
  expect_equal(normalizePath(dirname(store$home), winslash = "/"), normalizePath(root, winslash = "/")); expect_false(dir.exists(store$home))           # nothing on disk until a region asks
  a <- region_view(p, test_box(p)); b <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p)); c3 <- region_view(p, region_resolve(region_mask(mask30(c(6, 8, 9)), 30), p))
  id <- basename(store$home)
  expect_equal(store$url(a, "series_exposure.png"), sprintf("regional/%s/r1/series_exposure.png", id))
  expect_equal(store$file(a, "series_exposure.png"), file.path(store$home, "r1", "series_exposure.png")); expect_true(dir.exists(file.path(store$home, "r1")))
  expect_null(store$get(a, "x")); store$set(a, "x", 1); expect_equal(store$get(a, "x"), 1)
  expect_equal(store$url(region_view(p, test_box(p)), "x.png"), sprintf("regional/%s/r1/x.png", id))   # the same region, resolved again: its folder
  writeLines("a", store$file(a, "x.png"))
  # another region: a folder of its own, nothing kept from the first, whose folder stays for now
  expect_equal(store$url(b, "x.png"), sprintf("regional/%s/r2/x.png", id)); expect_null(store$get(b, "x"))
  expect_true(file.exists(file.path(store$home, "r1", "x.png")))
  # two drawn regions with the same data cells and the same number of cells listed, another land cell: two regions (their samples differ)
  expect_equal(b$label, c3$label); expect_equal(b$rr$cells, c3$rr$cells)
  expect_equal(store$url(c3, "x.png"), sprintf("regional/%s/r3/x.png", id))
  expect_false(dir.exists(file.path(store$home, "r1"))); expect_true(dir.exists(file.path(store$home, "r2")))   # the first went one change late
  # the first region again is a new region to the store
  expect_equal(store$url(a, "x.png"), sprintf("regional/%s/r4/x.png", id)); expect_null(store$get(a, "x"))
  expect_false(dir.exists(file.path(store$home, "r2")))
  # the session ends: its folder goes, the root stays
  s$end()
  expect_false(dir.exists(store$home)); expect_true(dir.exists(root))
  # two sessions have two folders
  expect_false(identical(region_store(fake_session(), root)$home, region_store(fake_session(), root)$home))
  expect_equal(REGION_STORE_PREFIX, "regional"); expect_true(startsWith(normalizePath(region_store_root(), winslash = "/", mustWork = FALSE), normalizePath(tempdir(), winslash = "/")))
  unlink(root, recursive = TRUE)
})

test_that("a region's series is drawn once per region and metric, at the size of the cache's series", {
  skip_if_not_installed("png")
  p <- square_product(); root <- tempfile("store"); s <- fake_session(); store <- region_store(s, root)
  v <- region_view(p, test_box(p)); sz <- panel_size(p, "series")
  r <- region_series(p, v, "exposure", store)
  expect_equal(names(r), c("src", "geom", "title", "values"))
  f <- file.path(store$home, "r1", "series_exposure.png")
  expect_equal(r$src, sprintf("regional/%s/r1/series_exposure.png", basename(store$home))); expect_true(file.exists(f))
  expect_equal(dim(png::readPNG(f))[1:2], c(sz$h, sz$w))
  expect_equal(r$title, "Total exposure in the box 82.9W to 82.5W, 26.25N to 26.5N"); expect_equal(r$values, v$table$exposure)
  expect_equal(names(r$geom), c("x0", "x1", "y0", "y1", "n")); expect_equal(r$geom$n, length(p$viewer_months))
  expect_identical(png::readPNG(f), shot_series(p, draw_view_series(p, v, "exposure")))
  # asked again: the picture of before, not drawn again
  writeLines("kept", f)
  again <- region_series(p, v, "exposure", store)
  expect_identical(again, r); expect_equal(readLines(f), "kept")
  # another metric: another picture in the same folder
  k <- region_series(p, v, "n_ge10k", store)
  expect_match(k$src, "/r1/series_n_ge10k.png", fixed = TRUE); expect_true(file.exists(file.path(store$home, "r1", "series_n_ge10k.png"))); expect_equal(k$values, v$table$n_ge10k)
  # no view, no store, a metric the style lacks or the table lacks: nothing, and the whole domain's series stays
  expect_null(region_series(p, NULL, "exposure", store)); expect_null(region_series(p, v, "exposure", NULL)); expect_null(region_series(p, v, "nope", store))
  w <- v; w$table$n_ge10k <- NULL
  expect_null(region_series(p, w, "n_ge10k", store))
  # nothing is written under the cache
  expect_false(startsWith(normalizePath(f, winslash = "/"), normalizePath(file.path(portal_root, "cache"), winslash = "/", mustWork = FALSE)))
  s$end(); unlink(root, recursive = TRUE)
})

test_that("the series' message and tips take the region's picture, geometry and numbers; without a region they are as before", {
  p <- square_product(); vm <- p$viewer_months
  v <- region_view(p, test_box(p))
  geom <- list(exposure = list(x0 = 0.1, x1 = 0.9, y0 = 0.2, y1 = 0.8, n = 2))
  before <- series_message(p, geom, "exposure", "202402", "w", tips = TRUE)
  expect_identical(series_message(p, geom, "exposure", "202402", "w", tips = TRUE, region = NULL), before)
  expect_match(before$src, "series_exposure.png", fixed = TRUE); expect_equal(as.character(before$tips), c("2024-01 | 0 cells/L", "2024-02 | 5,560,000 cells/L"))
  r <- list(src = "regional/s1/r1/series_exposure.png", geom = list(x0 = 0.2, x1 = 0.8, y0 = 0.25, y1 = 0.75, n = 2), title = "Total exposure in the box", values = v$table$exposure)
  msg <- series_message(p, geom, "exposure", "202402", "w", tips = TRUE, region = r)
  expect_equal(msg$src, r$src); expect_equal(msg$alt, "Total exposure in the box; click or drag to pick a month"); expect_equal(msg$title, "")
  expect_equal(unlist(msg[c("x0", "x1", "n")]), c(x0 = 0.2, x1 = 0.8, n = 2)); expect_equal(msg$left, 80); expect_equal(msg$top, 25); expect_equal(msg$height, 50)
  # the tips are the region's numbers, in the form of the whole domain's: the exposure to three figures in the product's units
  expect_equal(as.character(msg$tips), sprintf("%s | %s cells/L", c("2024-01", "2024-02"), vapply(colSums(p$values[c(8, 9, 10, 14, 15, 16), vm]), function(x) format(signif(x, 3), big.mark = ",", scientific = FALSE, trim = TRUE), "")))
  expect_null(series_message(p, geom, "exposure", "202401", "w", region = r)$tips); expect_equal(series_message(p, geom, "exposure", "202401", "w", region = r)$left, 20)
  expect_null(series_message(p, geom, "exposure", "199001", "w", region = r)$left)                   # a month outside the series: no line
  # a metric the cache has no geometry for is still shown for a region, which brings its own
  expect_equal(series_message(p, list(), "exposure", "202402", "w", region = r)$src, r$src); expect_equal(series_message(p, list(), "exposure", "202402", "w")$src, BLANK_IMG)
  # the tips of another metric: whole numbers in the units of its axis
  expect_equal(series_tips(p, "n_ge10k", v$table$n_ge10k), sprintf("%s | %d grid cells", c("2024-01", "2024-02"), colSums(p$values[c(8, 9, 10, 14, 15, 16), vm] >= 1e4)))
  expect_identical(series_tips(p, "n_ge10k"), series_tips(p, "n_ge10k", p$summary$n_ge10k[match(vm, p$summary$yrmo)]))
})

test_that("the Dashboard's series follows the region: the cache's series for the whole domain, the region's picture, line and tips with a region", {
  skip_if_not_installed("png")
  p <- square_product(); root <- tempfile("cache_root"); dir.create(root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2L)); nav <- shiny::reactiveVal("mini")
  disk <- function(src) file.path(region_store_root(), sub("^regional/", "", src))
  home <- NULL
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root, nav = nav), {
    session$flushReact()
    s <- function() session$userData$panel_msgs[["mini-series-wrap"]]
    forget <- function() session$userData$panel_msgs[["mini-series-wrap"]] <- NULL   # so that a message sent again would show
    to <- function(m) { month$yrmo(m); session$flushReact(); session$elapse(150); session$flushReact() }
    # the whole domain: the cache's series and its tips, as before; no folder of the session
    whole <- s()
    expect_equal(whole$src, sprintf("%s/series_exposure.png", p$cache)); expect_equal(as.character(whole$tips), c("2024-01 | 0 cells/L", "2024-02 | 5,560,000 cells/L"))
    # a box: the region's picture from the session's folder, its title, and the region's tips
    session$setInputs(`region-region` = "box", `region-west` = -82.9, `region-east` = -82.5, `region-south` = 26.25, `region-north` = 26.5)
    box <- s()
    expect_match(box$src, "^regional/[^/]+/r1/series_exposure[.]png$"); expect_true(file.exists(disk(box$src)))
    home <<- dirname(dirname(disk(box$src)))
    expect_equal(box$alt, "Total exposure in the box 82.9W to 82.5W, 26.25N to 26.5N; click or drag to pick a month")
    expect_equal(as.character(box$tips), sprintf("%s | %s cells/L", c("2024-01", "2024-02"), vapply(colSums(p$values[c(8, 9, 10, 14, 15, 16), p$viewer_months]), function(x) format(signif(x, 3), big.mark = ",", scientific = FALSE, trim = TRUE), "")))
    expect_equal(box$n, 2); expect_true(box$left > 0 && box$left < 100)
    # a month change moves the line and draws nothing: the same picture, no tips again
    writeLines("kept", disk(box$src))
    to("202401")
    expect_equal(s()$src, box$src); expect_true(s()$left < box$left); expect_null(s()$tips); expect_equal(readLines(disk(box$src)), "kept")
    # another metric: its picture in the region's folder, its tips
    session$setInputs(`series-metric` = "n_ge10k"); session$flushReact()
    expect_match(s()$src, "^regional/[^/]+/r1/series_n_ge10k[.]png$"); expect_true(file.exists(disk(s()$src)))
    expect_equal(as.character(s()$tips), sprintf("%s | %d grid cells", c("2024-01", "2024-02"), colSums(p$values[c(8, 9, 10, 14, 15, 16), p$viewer_months] >= 1e4)))
    expect_equal(s()$alt, "Grid cells at or above 10k cells/L in the box 82.9W to 82.5W, 26.25N to 26.5N; click or drag to pick a month")
    # the first metric again: the picture of before, not drawn again, with its tips
    session$setInputs(`series-metric` = "exposure"); session$flushReact()
    expect_equal(s()$src, box$src); expect_equal(readLines(disk(box$src)), "kept"); expect_equal(as.character(s()$tips), as.character(box$tips))
    # a drawn region: a folder of its own
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(7, 8, 9)))
    expect_match(s()$src, "^regional/[^/]+/r2/series_exposure[.]png$"); expect_match(s()$alt, "^Total exposure in the drawn region of 3 cells;")
    expect_equal(as.character(s()$tips)[2], "2024-02 | 5,500 cells/L")
    # a region that cannot be used: the whole domain's series
    session$setInputs(`region-cells` = "")
    expect_equal(s()$src, whole$src); expect_equal(as.character(s()$tips), as.character(whole$tips))
    # another page shows: a region set there draws nothing and the series stays the whole domain's; the region's comes on the way back
    nav(data_nav_value(p)); session$flushReact()
    forget()
    session$setInputs(`region-region` = "box")
    expect_null(s()); expect_false(dir.exists(file.path(home, "r3")))
    to("202402"); expect_equal(s()$src, whole$src)                       # the months still move the line of the series that is there
    nav("mini"); session$flushReact()
    expect_match(s()$src, "^regional/[^/]+/r3/series_exposure[.]png$"); expect_true(file.exists(disk(s()$src))); expect_equal(as.character(s()$tips), as.character(box$tips))
    # the whole domain between two visits of the same region: the cache's series, then the region's picture of before
    mine <- s()$src
    session$setInputs(`region-region` = "domain")
    expect_equal(s()$src, whole$src); expect_equal(as.character(s()$tips), as.character(whole$tips))
    session$setInputs(`region-region` = "box")
    expect_equal(s()$src, mine)
    # a tool's setting, which changes no region, sends no series again
    forget(); session$setInputs(`region-tool` = "brush"); expect_null(s())
  })
  expect_false(dir.exists(home))   # the session ended: its folder is gone
  unlink(root, recursive = TRUE)
})

test_that("a session that keeps the whole domain has no folder, and the app registers the store once", {
  p <- square_product(); root <- tempfile("cache_root"); dir.create(root)
  prerender_product(p, root = root, quiet = TRUE)
  before <- list.files(region_store_root())
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2L))
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root, nav = shiny::reactiveVal("mini")), {
    session$flushReact()
    month$yrmo("202401"); session$flushReact(); session$elapse(150); session$flushReact()
    session$setInputs(`series-metric` = "n_ge10k"); session$flushReact()
    expect_match(session$userData$panel_msgs[["mini-series-wrap"]]$src, sprintf("%s/series_n_ge10k.png", p$cache), fixed = TRUE)
  })
  expect_equal(list.files(region_store_root()), before)
  app <- readLines(file.path(portal_root, "app.R"), warn = FALSE)
  expect_equal(sum(grepl("region_store_register()", app, fixed = TRUE)), 1L)
  expect_lt(grep("addResourcePath(\"cache\"", app, fixed = TRUE), grep("region_store_register()", app, fixed = TRUE))
  # the series' scripts are the whole domain's: the message's handler takes the region's picture as it takes the cache's
  panels <- readLines(file.path(portal_root, "www", "panels.js"), warn = FALSE)
  expect_true(any(grepl("Shiny.addCustomMessageHandler(\"portal-series\"", panels, fixed = TRUE)))
  unlink(root, recursive = TRUE)
})
