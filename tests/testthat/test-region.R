# The region of a data download (issue #3) on the fixture grid (6 columns by 5 rows: column 1 land,
# column 6 water without data, columns 2 to 5 the data cells): the whole domain resolved to cells,
# its samples, its window and its names. The box and the set of cells join with their steps.

test_that("the whole domain resolves to every cell, the data cells selected, and names itself", {
  p <- mini_product()
  r <- region_domain()
  expect_s3_class(r, "region"); expect_equal(r$type, "domain")
  rr <- region_resolve(r, p)
  expect_s3_class(rr, "region_resolved"); expect_true(rr$ok); expect_equal(rr$message, "")
  expect_equal(rr$inside, 1:30)
  expect_equal(rr$cells, which(p$cells$domain)); expect_equal(rr$n_cells, 20)
  expect_equal(rr$km2, sum(p$cells$km2[p$cells$domain])); expect_equal(rr$km2, 348)
  expect_equal(c(rr$n_land, rr$n_nodata), c(5, 5))                 # the land column and the column of water without data
  expect_length(rr$notes, 0)
  expect_equal(region_label(rr), "the whole domain")
  expect_equal(region_tag(r), ""); expect_equal(region_arg(r), "domain")   # no mark in the names of its files
  expect_equal(region_given(rr), c("As given: the whole domain.", "The rule: every grid cell with data is included, and every sample of the bundle in these months."))
})

test_that("a region comes from what a caller holds: itself, nothing, or its form on the command line", {
  expect_identical(as_region(region_domain()), region_domain())
  expect_identical(as_region(NULL), region_domain())
  expect_identical(as_region("domain"), region_domain())
  expect_identical(region_parse(region_arg(region_domain())), region_domain())
  expect_error(region_parse("moon"), "Unknown region: moon (available: domain, box:<west>,<east>,<south>,<north>, cells:<file>)", fixed = TRUE)
  expect_error(as_region(1:3), "Not a region")
  expect_identical(region_resolve(NULL, mini_product())$region, region_domain())
})

test_that("the window of a set of cells is the rectangle of whole cells around it, in file order", {
  p <- mini_product()
  w <- region_resolve(region_domain(), p)$window
  expect_equal(c(w$col0, w$col1, w$row0, w$row1, w$ncols, w$nrows), c(1, 6, 1, 5, 6, 5))
  expect_identical(w$extent, as.numeric(p$grid$extent))            # the whole grid: its extent, exactly
  expect_equal(w$cells, 1:30)
  v <- region_window(c(15, 8), p)                                   # columns 2 to 3, rows 2 to 3
  expect_equal(c(v$col0, v$col1, v$row0, v$row1, v$ncols, v$nrows), c(2, 3, 2, 3, 2, 2))
  expect_equal(v$extent, c(-83 + 1 / 6, -82.5, 26.2, 26.4))
  expect_equal(v$cells, c(8, 9, 14, 15))                            # row by row from the northwest corner
  one <- region_window(22, p)                                       # one cell: column 4, row 4
  expect_equal(c(one$ncols, one$nrows), c(1, 1)); expect_equal(one$cells, 22)
  expect_equal(one$extent, c(-82.5, -82 - 1 / 3, 26.1, 26.2))
  expect_identical(one$extent[1], -82.5)                            # an edge that is a round number comes out exact
})

test_that("the samples of the whole domain are every row of the months asked", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  expect_equal(region_samples(rr, p, c("202401", "202402")), 1:7)
  expect_equal(region_samples(rr, p, "202401"), 1)
  expect_length(region_samples(rr, p, "202403"), 0)
  expect_true(all(region_holds(rr, c(-200, 0), c(95, 0))))          # the whole domain holds every point
  q <- p; q$samples <- NULL
  expect_length(region_samples(rr, q, "202402"), 0)
})

test_that("a grid that does not list its cells in cell order is refused", {
  p <- mini_product(); p$cells$cell <- rev(p$cells$cell)
  expect_error(region_resolve(region_domain(), p), "does not list the cells in cell order")
})

test_that("the whole domain of the real product is the grid's data cells in the grid's own window", {
  p <- real_product()
  rr <- region_resolve(region_domain(), p)
  expect_equal(rr$n_cells, p$grid$n_domain)
  expect_equal(c(rr$n_land, rr$n_nodata), c(nrow(p$cells) - p$grid$n_water, p$grid$n_water - p$grid$n_domain))
  expect_equal(c(rr$window$ncols, rr$window$nrows), c(p$grid$ncols, p$grid$nrows))
  expect_identical(rr$window$extent, as.numeric(p$grid$extent))
  expect_equal(rr$window$cells, seq_len(nrow(p$cells)))
  expect_equal(length(region_samples(rr, p, p$viewer_months)), sum(p$samples$yrmo %in% p$viewer_months))
})
