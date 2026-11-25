mini_def <- function() product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                                   source = list(repo = "none/none", path = "none", branch = "main"),
                                   panels = c("map", "series", "bands", "samples", "thumbs", "info"),
                                   style_file = "config/style/redtide.json", info = "info_lines_redtide")

test_that("product_def validates its fields", {
  d <- mini_def()
  expect_s3_class(d, "product_def"); expect_equal(d$bundle, "mini_toy")
  expect_error(product_def(id = "Bad Id", name = "x", bundle = "b", layer = "l", source = list(repo = "r", path = "p", branch = "b"), panels = "map", style_file = "s", info = "i"), "lowercase")
  expect_error(product_def(id = "ok", name = "x", bundle = "b", layer = "l", source = list(repo = "r", path = "p", branch = "b"), panels = "mapp", style_file = "s", info = "i"), "panels")
})

test_that("make_product builds the object, drops the placeholder from the viewer months and validates", {
  b <- read_bundle(fixture_dir)
  p <- make_product(mini_def(), b, root = portal_root)
  expect_equal(p$viewer_months, c("202401", "202402"))
  expect_equal(dim(p$values), c(30, 12)); expect_equal(nrow(p$months), 12)
  expect_equal(p$units, "cells/L"); expect_equal(p$total_column, "exposure")
  expect_equal(p$layer_name, "A toy layer, cells/L")                 # the layer's name in layers.csv
  expect_equal(length(p$palette$colors), 402)
  expect_true(is.function(p$info))
  expect_equal(nchar(p$key), 8)
  expect_true(all(c("map", "bands", "samples") %in% p$panels))
  expect_true(validate_product(p))
  lines <- p$info(p$summary[2, ], p)
  expect_match(lines[1], "^Clipping method: VIIRS \\+ hulls nearshore$")
  expect_match(lines[2], "^Nearshore hull fill: 2 cells \\(fit converged\\)$")
  expect_true(any(grepl("^Exposure rank: 1 of 2 months$", lines)))
})

test_that("validate_product refuses a grid without a required column and a product whose classes do not sum", {
  b <- read_bundle(fixture_dir)
  p <- make_product(mini_def(), b, root = portal_root)
  q <- p; q$cells$domain <- NULL
  expect_error(validate_product(q), "required column")
  q <- p; q$summary$n_pos[2] <- q$summary$n_pos[2] + 1L
  expect_error(validate_product(q), "do not sum")
})

test_that("union_months merges the viewer months of several products", {
  b <- read_bundle(fixture_dir)
  p <- make_product(mini_def(), b, root = portal_root)
  q <- p; q$viewer_months <- c("202312", "202401")
  expect_equal(union_months(list(p, q)), c("202312", "202401", "202402"))
})

test_that("products_from_bundle gives one product per layer", {
  tmp <- tempfile("root_"); dir.create(file.path(tmp, "data", "two_layers"), recursive = TRUE)
  writeLines(c("\"id\",\"name\",\"units\"", "\"gag\",\"Gag grouper\",\"t/km2\"", "\"rec\",\"Recreational fleet\",\"days\""), file.path(tmp, "data", "two_layers", "layers.csv"))
  defs <- products_from_bundle("two_layers", source = list(repo = "r/r", path = "p", branch = "main"), panels = c("map", "series"),
                               style_file = "config/style/ecospace.json", info = "info_lines_redtide", root = tmp)
  expect_equal(names(defs), c("gag", "rec")); expect_equal(defs$rec$layer, "rec"); expect_equal(defs$gag$name, "Gag grouper")
  unlink(tmp, recursive = TRUE)
})

test_that("a product on a schema 1.0 bundle has one palette; with_palette returns it unchanged", {
  p <- make_product(mini_def(), read_bundle(fixture_dir), root = portal_root)
  expect_equal(palette_names(p), "default"); expect_false(is_alt_palette(p))
  expect_identical(with_palette(p, "default"), p); expect_identical(with_palette(p, NULL), p)
  expect_error(with_palette(p, "red"), "no palette")
})

test_that("with_palette swaps the palette, the key and the cache folder, and nothing else", {
  p <- mini_product_palettes()
  r <- with_palette(p, "red")
  expect_true(is_alt_palette(r)); expect_false(is_alt_palette(p))
  expect_equal(r$palette$colors[2], "#FDECEC"); expect_equal(p$palette$colors[2], "#E6F4FB")
  expect_equal(r$key, p$variants$red$key); expect_equal(r$cache, file.path("cache", "mini_toy", r$key))
  expect_equal(r$palette$breaks, p$palette$breaks)
  same <- setdiff(names(p), c("palette", "key", "cache", "palette_name", "style"))
  expect_identical(r[same], p[same])
  expect_identical(with_palette(r, "rainbow")[c("palette", "key", "cache", "palette_name")], p[c("palette", "key", "cache", "palette_name")])
  expect_true(validate_product(r))
  expect_equal(palette_label(p, "red"), "Red"); expect_equal(palette_label(p, "rainbow"), "ROYGB"); expect_equal(palette_label(p, "other"), "other")
})
