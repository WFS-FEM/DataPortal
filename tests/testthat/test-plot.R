# The plot functions on the fixture product: every panel renders to a PNG of the requested size for a
# month with data, an all-zero month and a placeholder; no pixel comparison (the look is judged by eye).
mini_product <- function() {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = c("map", "series", "bands", "samples", "thumbs", "info"),
                     style_file = "config/style/redtide.json", info = "info_lines_redtide")
  make_product(def, read_bundle(fixture_dir), root = portal_root)
}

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
  }
  # the areas agree with the bundle's own summary columns
  row <- p$summary[p$summary$yrmo == "202402", ]
  l <- p$info(row, p)
  expect_equal(l[grepl("^Area > 10k:", l)], sprintf("Area > 10k: %s km2 (%s cells)", fmt_n(round(row$km2_ge10k)), fmt_n(row$n_ge10k)))
  expect_match(l[grepl("^Area > 1M:", l)], sprintf("\\(%s cells\\)$", fmt_n(row$n_ge1M)))
  expect_match(p$info(p$summary[p$summary$yrmo == "202402", ], p)[3], "^Maximum cell: [0-9.]+[kMB]? cells/L$")
})
