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
  render_png(f, 400, 300, 72, { par(mar = c(0.5, 0.5, 2, 0.5)); draw_samples(pts, g, st, main = "s", info = sample_info_lines(row, st)) })
  expect_equal(png_dims(f), c(400, 300))
  render_png(f, 400, 300, 72, { par(mar = c(0.5, 0.5, 2, 0.5)); draw_samples(p$samples[0, ], g, st, main = "s") })
  expect_equal(png_dims(f), c(400, 300))
  render_png(f, 400, 300, 72, { par(mar = c(2.5, 3.5, 2, 0.5)); draw_bands(row, st, ymax = 10, main = "c") })
  expect_equal(png_dims(f), c(400, 300))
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
  render_png(f, 1600, 1000, 100, draw_dashboard(p, "202402"))
  expect_equal(png_dims(f), c(1600, 1000))
  row <- render_png(f, 1600, 1000, 100, draw_dashboard(p, "202401"))
  expect_equal(png_dims(f), c(1600, 1000))
  expect_error(draw_dashboard(p, "199001"), "No month")
  unlink(f)
})
