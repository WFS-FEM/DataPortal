test_that("to_z turns a cell-order vector into the image() orientation", {
  # 3 columns x 2 rows: cells 1-3 are the top row (north), 4-6 the bottom row
  z <- to_z(1:6, 3, 2)
  expect_equal(dim(z), c(3, 2))
  expect_equal(z[, 1], c(4, 5, 6))   # second index 1 = south = the bottom row
  expect_equal(z[, 2], c(1, 2, 3))
})

test_that("map_geometry takes the axes and the bitmaps from the bundle's grid", {
  b <- read_bundle(fixture_dir)
  style <- read_style_file(file.path(portal_root, "config", "style", "redtide.json"))
  g <- map_geometry(b$grid, b$cells, style)
  expect_equal(g$ncols, 6); expect_equal(g$nrows, 5)
  expect_equal(g$xs, sort(unique(b$cells$lon))); expect_equal(g$ys, sort(unique(b$cells$lat)))
  expect_equal(g$xlim, c(-83, -82)); expect_equal(g$ylim, c(26, 26.5))
  expect_equal(sum(!is.na(g$land_z)), sum(!b$cells$water))
  expect_equal(sum(!is.na(g$nodata_z)), sum(b$cells$water & !b$cells$domain))
  expect_equal(g$asp, 1 / cos(27.5 * pi / 180))
})
