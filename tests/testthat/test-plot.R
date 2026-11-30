# The plot functions on the fixture product (mini_product(), helper-source.R): every panel renders to
# a PNG of the requested size for a month with data, an all-zero month and a placeholder; no pixel
# comparison (the look is judged by eye).
png_dims <- function(file) {
  skip_if_not_installed("png")
  dim(png::readPNG(file))[2:1]   # width, height
}

test_that("render_png writes a PNG of the requested pixel size and replaces an older file", {
  f <- file.path(tempdir(), "render_test.png")
  render_png(f, 300, 200, 72, { plot.new(); text(0.5, 0.5, "x") })
  expect_true(file.exists(f)); expect_gt(file.info(f)$size, 200)
  expect_equal(png_dims(f), c(300, 200))
  render_png(f, 150, 100, 72, { par(mar = c(0, 0, 0, 0)); plot.new() })
  expect_equal(png_dims(f), c(150, 100))
  expect_false(file.exists(sub("[.]png$", "_tmp.png", f)))
  expect_error(render_png(f, 150, 100, 72, stop("boom")), "Rendering failed.*boom")
  expect_false(file.exists(sub("[.]png$", "_tmp.png", f)))
  unlink(f)
})

test_that("draw_map renders a month with values, an all-zero month and a placeholder", {
  p <- mini_product(); g <- p$geometry; st <- p$style
  f <- file.path(tempdir(), "map_test.png")
  for (case in list(list(v = p$values[, "202402"], ph = NULL), list(v = p$values[, "202401"], ph = NULL), list(v = NULL, ph = "none"))) {
    render_png(f, 400, 300, 72, { par(mar = c(0.5, 0.5, 2, 4)); draw_map(case$v, g, p$palette, st, main = "t", info = c("a", "b"), cbar = !is.null(case$v), placeholder = case$ph) })
    expect_equal(png_dims(f), c(400, 300))
  }
  unlink(f)
})

test_that("draw_samples renders with and without samples; draw_bands and draw_series render", {
  p <- mini_product(); g <- p$geometry; st <- p$style
  f <- file.path(tempdir(), "panel_test.png")
  row <- p$summary[p$summary$yrmo == "202402", ]
  pts <- p$samples[p$samples$yrmo == "202402", ]
  expect_gt(nrow(pts), 0)
  render_png(f, 400, 300, 72, { par(mar = c(0.5, 0.5, 2, 0.5)); draw_samples(pts, g, st, main = "s", row = row) })
  expect_equal(png_dims(f), c(400, 300))
  render_png(f, 400, 300, 72, { par(mar = c(0.5, 0.5, 2, 0.5)); draw_samples(p$samples[0, ], g, st, main = "s") })
  expect_equal(png_dims(f), c(400, 300))
  render_png(f, 400, 300, 72, { par(mar = c(2.5, 3.5, 2, 0.5)); draw_bands(row, st, ymax = 10, main = "c") })
  expect_equal(png_dims(f), c(400, 300))
  # the value histogram: one count per 100k bin and the above-top count last, the sum the positives of the month
  v <- p$values[, "202402"]
  counts <- NULL
  render_png(f, 400, 400, 72, { par(mar = c(3, 3.5, 2, 0.5)); counts <- draw_dist(v, p$palette, st, main = "d") })
  expect_equal(png_dims(f), c(400, 400))
  expect_length(counts, 40 + 1)
  expect_equal(sum(counts), sum(!is.na(v) & v > 0))
  expect_equal(counts[41], sum(!is.na(v) & v > 4e6))
  render_png(f, 400, 400, 72, { par(mar = c(3, 3.5, 2, 0.5)); counts <- draw_dist(p$values[, "202401"], p$palette, st) })
  expect_equal(sum(counts), 0)
  geom <- NULL
  render_png(f, 900, 300, 72, { par(mar = c(2.5, 4.5, 1.5, 1)); geom <- draw_series(p$summary, p$months, st, metric = "exposure", viewer_months = p$viewer_months, at = "202402") })
  expect_equal(geom$n, 2)
  expect_true(geom$x0 > 0 && geom$x0 < geom$x1 && geom$x1 < 1)
  expect_true(geom$y0 > 0 && geom$y0 < geom$y1 && geom$y1 < 1)
  expect_error(draw_series(p$summary, p$months, st, metric = "nope"), "Unknown series metric")
  unlink(f)
})

test_that("the count box has the outline the style gives it: none on the red tide maps, the first design's gray without the entry", {
  p <- mini_product(); st <- p$style
  expect_false(st$map$info$border)   # config/style/redtide.json (Holden, 23 Nov 2026)
  expect_true(is.na(box_border(st)))
  gray <- st; gray$map$info$border <- "gray60"; absent <- st; absent$map$info$border <- NULL
  expect_equal(box_border(gray), "gray60"); expect_equal(box_border(absent), "gray60")
  expect_equal(box_border(list(map = list(info = list(border = "black")))), "black")
  f <- file.path(tempdir(), "box_border_test.png")
  shot <- function(style) { q <- p; q$style <- style; render_png(f, 600, 535, 85, draw_panel(q, "main", "202402")); png::readPNG(f)[, , 1:3] }
  none <- shot(st); outlined <- shot(gray)
  expect_identical(shot(absent), outlined)
  d <- rowSums(abs(none - outlined), dims = 2) > 0   # the pixels the outline changes: a thin line around the box, nothing else
  expect_gt(sum(d), 100); expect_lt(mean(d), 0.02)
  expect_true(all(none[d] > outlined[d] - 1e-9))     # white, or the map, where the gray line was
  unlink(f)
})

test_that("draw_series shades the eras unless told not to, and takes the width of the month line", {
  p <- mini_product(); st <- p$style
  f <- file.path(tempdir(), "series_eras_test.png")
  shot <- function(...) {
    geom <- NULL
    render_png(f, 900, 300, 72, { par(mar = c(2.5, 4.5, 1.5, 1)); geom <- draw_series(p$summary, p$months, st, metric = "exposure", viewer_months = p$viewer_months, at = "202402", ...) })
    list(a = png::readPNG(f)[, , 1:3], g = geom)
  }
  d <- shot(); plain <- shot(eras = FALSE)
  expect_identical(shot(eras = TRUE, lwd_month = 2)$a, d$a)   # the defaults: the series of the app and the cache
  expect_equal(plain$g, d$g)                                  # the same plot region either way
  expect_false(identical(plain$a, d$a))
  # left of the first month, at mid height, under the era legend: the era's shade, or white without the eras
  g <- d$g
  col <- floor((g$x0 - 0.25 * (g$x1 - g$x0)) * 900) + 1; row <- floor((1 - (g$y0 + g$y1) / 2) * 300) + 1
  expect_false(all(d$a[row, col, ] == 1)); expect_true(all(plain$a[row, col, ] == 1))
  # the gold of the satellite-served month (February): there with the eras, nowhere without them
  gold <- function(a) sum(a[, , 2] - a[, , 3] > 0.1)   # more green than blue: not a gray, not the line's purple, not the month line's red
  expect_gt(gold(d$a), 100); expect_equal(gold(plain$a), 0)
  red <- function(a) sum(a[, , 1] > 0.9 & a[, , 2] < 0.3 & a[, , 3] < 0.3)
  expect_gt(red(shot(lwd_month = 6)$a), 1.5 * red(d$a))      # a wider month line
  unlink(f)
})

test_that("draw_dashboard renders a month with data and the first month (no previous)", {
  p <- mini_product()
  f <- file.path(tempdir(), "dash_test.png")
  render_png(f, 1600, 1800, 100, draw_dashboard(p, "202402"))
  expect_equal(png_dims(f), c(1600, 1800))
  row <- render_png(f, 1600, 1800, 100, draw_dashboard(p, "202401"))
  expect_equal(png_dims(f), c(1600, 1800))
  expect_error(draw_dashboard(p, "199001"), "No month")
  unlink(f)
})

test_that("the key-information lines name the method, the hull fill and the maximum cell", {
  p <- mini_product()
  for (m in c("202401", "202402")) {
    l <- p$info(p$summary[p$summary$yrmo == m, ], p)
    expect_match(l[1], "^Clipping method: ")
    expect_match(l[2], "^Nearshore hull fill: ")
    expect_true(any(grepl("^Maximum cell: ", l)))
    expect_equal(sum(grepl("^Area > (10k|100k|1M): [0-9,]+ km2 \\([0-9,]+ cells\\)$", l)), 3)
    expect_false(any(grepl("^Month: |^Total exposure: |^By class: |FWC samples", l)))   # the title and the count boxes carry those
    expect_match(l[length(l)], "^Exposure rank: ")
  }
  # the same number of lines for a zero month and a month with data, so the box keeps its height
  z <- p$info(p$summary[p$summary$yrmo == "202401", ], p); d <- p$info(p$summary[p$summary$yrmo == "202402", ], p)
  expect_length(z, length(d))
  expect_equal(z[length(z)], "Exposure rank: NA")
  expect_match(d[length(d)], "^Exposure rank: 1 of 2 months$")
  # the areas agree with the bundle's own summary columns
  row <- p$summary[p$summary$yrmo == "202402", ]
  l <- p$info(row, p)
  expect_equal(l[grepl("^Area > 10k:", l)], sprintf("Area > 10k: %s km2 (%s cells)", fmt_n(round(row$km2_ge10k)), fmt_n(row$n_ge10k)))
  expect_match(l[grepl("^Area > 1M:", l)], sprintf("\\(%s cells\\)$", fmt_n(row$n_ge1M)))
  expect_match(p$info(p$summary[p$summary$yrmo == "202402", ], p)[3], "^Maximum cell: [0-9.]+[kMB]? cells/L$")
})

test_that("the class histogram of the Dashboard scales its axis with the month, in whole cells (issue #19)", {
  skip_if_not_installed("png")
  p <- mini_product(); st <- p$style; sz <- panel_size(p, "hist")
  shot <- function(expr) { f <- tempfile(fileext = ".png"); on.exit(unlink(f)); render_png(f, sz$w, sz$h, sz$res, expr); png::readPNG(f) }
  # the ticks of an axis of counts: the whole numbers among the ticks barplot() would draw
  expect_equal(count_ticks(c(0, 0.2, 0.4, 0.6, 0.8, 1)), c(0, 1)); expect_equal(count_ticks(c(0, 0.5, 1, 1.5, 2, 2.5, 3)), c(0, 1, 2, 3)); expect_equal(count_ticks(c(0, 200, 400, 600, 800)), c(0, 200, 400, 600, 800))
  # the panel of a month is the histogram with no fixed top: the month's own largest class, not the record's
  row <- p$summary[p$summary$yrmo == "202402", ]
  panel <- shot(draw_panel(p, "hist", "202402"))
  expect_identical(panel, shot({ par(mar = PANEL_MAR$hist); draw_bands(row, st) }))
  record <- function(x) max(as.matrix(x$summary[x$summary$yrmo %in% x$viewer_months, st$bands$columns]), 1)   # the largest class of the record, the top of before
  expect_false(identical(panel, shot({ par(mar = PANEL_MAR$hist); draw_bands(row, st, ymax = 50 * record(p)) })))   # a fixed, far higher top flattens the bars: another picture
  # so a month's panel does not change when another month of the record has larger classes
  q <- p; other <- q$summary$yrmo != "202402"; q$summary[other, st$bands$columns] <- q$summary[other, st$bands$columns] + 5000L
  expect_gt(record(q), record(p))
  expect_identical(shot(draw_panel(q, "hist", "202402")), panel)
  # the exported one-page dashboard scales as the panel does (Holden, 29 Nov 2026): no fixed top by default, so the page of a month
  # does not change when another month of the record has larger classes, and does with a top that is fixed
  expect_null(formals(draw_dashboard)$ymax); expect_false(exists("bands_ymax"))
  page <- function(x, ...) { f <- tempfile(fileext = ".png"); on.exit(unlink(f)); render_png(f, 1600, 1800, 100, draw_dashboard(x, "202402", ...)); png::readPNG(f) }
  whole <- page(p)
  expect_identical(page(q), whole); expect_false(identical(page(p, ymax = 50 * record(p)), whole))
})
