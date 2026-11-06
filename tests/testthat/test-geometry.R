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

test_that("cell_at finds the cell under a point in the bundle's cell order (the hover's arithmetic)", {
  b <- read_bundle(fixture_dir)
  expect_equal(cell_at(b$cells$lon, b$cells$lat, b$grid), b$cells$cell)   # every center its own cell
  ext <- as.numeric(b$grid$extent)
  expect_equal(cell_at(ext[1] + 0.01, ext[4] - 0.01, b$grid), 1)          # the northwest corner
  expect_equal(cell_at(ext[2] - 0.01, ext[3] + 0.01, b$grid), nrow(b$cells))   # the southeast corner
  expect_true(is.na(cell_at(ext[1] - 1, ext[3] + 0.1, b$grid)))          # west of the extent
  expect_true(is.na(cell_at(ext[1] + 0.1, ext[4], b$grid)))              # the northern edge itself is outside
  expect_equal(cell_at(c(ext[1] + 0.01, ext[2] + 1), c(ext[4] - 0.01, ext[3]), b$grid), c(1, NA))
})

test_that("cell_at agrees with grid.csv on the real bundle", {
  skip_if_not(dir.exists(real_bundle), "data/redtide_5min is not fetched")
  b <- read_bundle(real_bundle, verify = FALSE)
  expect_equal(cell_at(b$cells$lon, b$cells$lat, b$grid), b$cells$cell)
})
