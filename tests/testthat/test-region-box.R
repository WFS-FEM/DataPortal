# The bounding box of a data download (issue #3, step 4): a cell by its center, the edges included; a
# sample by its own position; every refusal with its reason; and the checks that the data of a box
# lie within the box, on the fixture with square cells (centers at -82.9375 ... -82.3125 and
# 26.5625 ... 26.0625; column 1 land, column 6 water without data) and on the real grid.

box <- function(p, w, e, s, n) region_resolve(region_box(w, e, s, n), p)

test_that("a box is written and read back, and names itself in words", {
  b <- region_box(-83.5, -82, 26.5, 28)
  expect_equal(b$type, "box"); expect_equal(region_arg(b), "box:-83.5,-82,26.5,28")
  expect_equal(region_parse("box:-83.5,-82,26.5,28"), b); expect_equal(as_region("box:-83.5,-82,26.5,28"), b)
  expect_equal(region_tag(b), "box_83.5W-82W_26.5N-28N")
  expect_equal(degrees_text(c(-83.5, 10)), c("83.5W", "10E")); expect_equal(degrees_text(c(-5, 26.5), "lat"), c("5S", "26.5N"))
  expect_error(region_parse("box:-83.5,-82,26.5"), "A box is written box:<west>,<east>,<south>,<north>, as in box:-83.5,-82,26.5,28", fixed = TRUE)
  expect_true(is.na(region_box("x", -82, 26, 27)$west)); expect_true(is.na(region_box(NULL, -82, 26, 27)$west))
})

test_that("a box holds the cells whose centers lie in it, the edges included, and the samples by their own positions", {
  p <- square_product()
  r <- box(p, -82.9, -82.5, 26.25, 26.5)                             # columns 2 to 4, rows 2 and 3
  expect_true(r$ok); expect_equal(r$cells, c(8L, 9L, 10L, 14L, 15L, 16L)); expect_equal(r$inside, r$cells)
  expect_equal(c(r$window$ncols, r$window$nrows), c(3, 2)); expect_equal(r$window$extent, c(-82.875, -82.5, 26.25, 26.5))
  expect_equal(region_label(r), "the box 82.9W to 82.5W, 26.25N to 26.5N")
  expect_match(region_given(r)[1], "^As given: a bounding box, west -82.9, east -82.5, south 26.25, north 26.5")
  edge <- box(p, -82.8125, -82.5625, 26.3125, 26.4375)               # the edges exactly on cell centers: those cells are in
  expect_equal(edge$cells, c(8L, 9L, 10L, 14L, 15L, 16L))
  inner <- box(p, -82.8125 + 1e-9, -82.5625 - 1e-9, 26.3125 + 1e-9, 26.4375 - 1e-9)   # a hair inside them: only the center cell's column is left
  expect_false(inner$ok)                                             # no center remains between them in latitude
  one <- box(p, -82.82, -82.80, 26.43, 26.44)                        # smaller than a cell, around one center
  expect_equal(one$cells, 8L); expect_equal(c(one$window$ncols, one$window$nrows), c(1, 1))
  mixed <- box(p, -83, -82.7, 26, 26.625)                            # the land column and the first water column
  expect_equal(mixed$n_land, 5); expect_equal(mixed$cells, c(2L, 8L, 14L, 20L, 26L)); expect_equal(mixed$window$ncols, 2)
  s <- p$samples[region_samples(r, p, c("202401", "202402")), ]      # the samples by their own longitude and latitude
  expect_true(all(s$lon >= -82.9 & s$lon <= -82.5 & s$lat >= 26.25 & s$lat <= 26.5)); expect_equal(nrow(s), 7)
  expect_equal(length(region_samples(box(p, -82.9, -82.75, 26.25, 26.5), p, "202402")), 2)   # cells 8 and 14
  expect_equal(region_holds(r, c(-82.9, -82.5, -82.91, -82.7), c(26.25, 26.5, 26.3, 26.51)), c(TRUE, TRUE, FALSE, FALSE))   # the edges are in
})

test_that("a box that cannot be used is refused with its reason, and one that reaches beyond the grid is cut at its edge", {
  p <- square_product(); msg <- function(...) { r <- box(p, ...); expect_false(r$ok); expect_equal(r$n_cells, 0L); r$message }
  expect_equal(msg(NA, -82.5, 26.25, 26.5), "The box needs four numbers, west, east, south and north: west missing or not a number")
  expect_equal(msg("a", -82.5, NA, 26.5), "The box needs four numbers, west, east, south and north: west, south missing or not a number")
  expect_equal(msg(-200, -82.5, 26.25, 26.5), "A longitude lies between -180 and 180")
  expect_equal(msg(26.2, 26.5, -82.9, 95), "A latitude lies between -90 and 90: are the longitudes and the latitudes swapped?")
  expect_equal(msg(82.5, 82.9, 26.25, 26.5), "The box lies outside the grid (longitude -83 to -82.25, latitude 26 to 26.625): longitudes west of Greenwich are negative (the grid runs from -83 to -82.25)")
  expect_equal(msg(82.9, 82.5, 26.25, 26.5), "The west edge (82.9) must be west of the east edge (82.5): longitudes west of Greenwich are negative (the grid runs from -83 to -82.25)")
  expect_equal(msg(82.9, -82.5, 26.25, 26.5), "The west edge (82.9) must be west of the east edge (-82.5): longitudes west of Greenwich are negative (the grid runs from -83 to -82.25)")   # one minus sign missing
  expect_equal(msg(-82.5, -82.9, 26.25, 26.5), "The west edge (-82.5) must be west of the east edge (-82.9): of two negative longitudes the west one is the larger number without its sign")
  expect_equal(msg(-82.9, -82.5, 26.5, 26.25), "The south edge (26.5) must be south of the north edge (26.25)")
  expect_equal(msg(-82.9, -82.5, 27, 28), "The box lies outside the grid (longitude -83 to -82.25, latitude 26 to 26.625)")
  expect_equal(msg(26.2, 26.5, -82.9, -82.5), "The box lies outside the grid (longitude -83 to -82.25, latitude 26 to 26.625): are the longitudes and the latitudes swapped?")
  expect_equal(msg(-82.80, -82.70, 26.40, 26.42), "The box holds no cell center: a cell belongs to a box when its center is inside (the nearest center is at longitude -82.8125, latitude 26.4375)")
  expect_equal(msg(-83, -82.9, 26, 26.625), "The box holds no grid cell with data: its 5 cells lie on land or on water without data")
  expect_equal(msg(-82.32, -82.30, 26.55, 26.57), "The box holds no grid cell with data: its cell lies on land or on water without data")   # water without data
  out <- box(p, -84, -82.5, 25, 26.3)                                # partly outside the grid
  expect_true(out$ok); expect_equal(out$notes, "The box reaches beyond the grid (longitude -83 to -82.25, latitude 26 to 26.625) and ends at its edge.")
  expect_equal(out$cells, c(20L, 21L, 22L, 26L, 27L, 28L))
  expect_length(box(p, -82.9, -82.5, 26.25, 26.5)$notes, 0)
  east <- box(p, -82.9, 82.5, 26.25, 26.5)                          # the east edge without its minus sign: a box to the grid's east edge, and two notes
  expect_true(east$ok); expect_equal(east$cells, c(8L, 9L, 10L, 11L, 14L, 15L, 16L, 17L))
  expect_equal(east$notes, c("The box reaches beyond the grid (longitude -83 to -82.25, latitude 26 to 26.625) and ends at its edge.", "The east edge (82.5) lies east of Greenwich: longitudes west of Greenwich are negative."))
  whole <- box(p, -90, -80, 20, 30); expect_equal(whole$cells, region_resolve(region_domain(), p)$cells)   # a box around the grid: every data cell
})

test_that("seeded random boxes agree with a plain loop over the cells, and a box and the rest of the domain sum to the whole", {
  for (p in list(square_product(), real_product())) {
    C <- p$cells; ext <- as.numeric(p$grid$extent); set.seed(3); months <- utils::tail(p$viewer_months, 2)
    dom <- region_resolve(region_domain(), p); whole <- monthly_table(p, dom, months)
    for (i in 1:25) {
      x <- sort(runif(2, ext[1] - 0.2, ext[2] + 0.2)); y <- sort(runif(2, ext[3] - 0.2, ext[4] + 0.2))
      r <- box(p, x[1], x[2], y[1], y[2])
      want <- integer(0)
      for (k in seq_len(nrow(C))) if (C$domain[k] && C$lon[k] >= x[1] && C$lon[k] <= x[2] && C$lat[k] >= y[1] && C$lat[k] <= y[2]) want <- c(want, k)
      expect_identical(r$cells, want, info = paste(i, p$id))
      if (!r$ok || length(want) == dom$n_cells) next
      rest <- dom; rest$cells <- setdiff(dom$cells, r$cells); rest$n_cells <- length(rest$cells)   # the rest of the domain
      a <- monthly_table(p, r, months); b <- p$values[rest$cells, months, drop = FALSE]
      expect_equal(a$exposure + unname(colSums(b)), whole$exposure, info = paste(i, p$id))
      expect_equal(a$n_pos + unname(colSums(b > 0)), whole$n_pos, info = paste(i, p$id))
      expect_true(all(region_holds(r, C$lon[r$cells], C$lat[r$cells])), info = paste(i, p$id))
    }
  }
  p <- real_product(); ext <- as.numeric(p$grid$extent); m <- p$viewer_months   # four quadrants that share no edge value: every sample of the grid's box in exactly one
  S <- p$samples[p$samples$yrmo %in% m, ]; inbox <- S$lon >= ext[1] & S$lon <= ext[2] & S$lat >= ext[3] & S$lat <= ext[4]
  x0 <- -84.123456; y0 <- 27.654321; expect_false(any(S$lon == x0 | S$lat == y0))
  q <- list(box(p, ext[1], x0, ext[3], y0), box(p, x0, ext[2], ext[3], y0), box(p, ext[1], x0, y0, ext[4]), box(p, x0, ext[2], y0, ext[4]))
  n <- vapply(q, function(r) length(region_samples(r, p, m)), 0L)
  expect_equal(sum(n), sum(inbox)); expect_equal(sum(vapply(q, function(r) r$n_cells, 0L)), p$grid$n_domain)
})

test_that("the real test box, Tampa Bay to Charlotte Harbor: 231 data cells in a window of 18 by 18, and 115,918 samples", {
  p <- real_product(); r <- box(p, -83.5, -82, 26.5, 28)
  expect_true(r$ok); expect_equal(r$n_cells, 231); expect_equal(c(r$window$ncols, r$window$nrows), c(18, 18)); expect_length(r$window$cells, 324)
  expect_identical(r$window$extent, c(-83.5, -82, 26.5, 28)); expect_equal(r$n_land, 93); expect_equal(r$n_nodata, 0)
  s <- p$samples[region_samples(r, p, p$viewer_months), ]
  expect_equal(nrow(s), 115918)
  expect_true(all(s$lon >= -83.5 & s$lon <= -82 & s$lat >= 26.5 & s$lat <= 28))
  expect_equal(as.vector(table(sample_cell_type(p, s$cell))[c("water", "coastal")]), c(83862, 32056))
  near <- p$samples[p$samples$yrmo %in% p$viewer_months & round(p$samples$lon, 6) >= -83.5 & round(p$samples$lon, 6) <= -82 & round(p$samples$lat, 6) >= 26.5 & round(p$samples$lat, 6) <= 28, ]
  expect_equal(nrow(near), 115922)                                   # four samples sit one floating-point step outside an edge: compared as stored, they are out
  expect_equal(region_near_samples(r, p, p$viewer_months), 4)        # the README of a download counts them
  expect_equal(region_near_samples(r, p, "201809"), 0); expect_equal(region_near_samples(region_resolve(region_domain(), p), p, p$viewer_months), 0)
})

test_that("a box drawn on the map holds the rectangle of whole cells under the drag: its edges, written to four decimals outward, take those cells and no other", {
  outward <- function(v, up) (if (up) ceiling(v * 1e4 - 1e-6) else floor(v * 1e4 + 1e-6)) / 1e4   # the rule of www/draw.js for the numbers it writes into the four fields
  for (p in list(square_product(), real_product())) {
    g <- p$grid; ext <- as.numeric(g$extent); C <- p$cells; set.seed(5)
    for (i in 1:40) {
      cols <- sort(sample.int(g$ncols, 2, replace = TRUE)); rows <- sort(sample.int(g$nrows, 2, replace = TRUE))   # a rectangle of whole cells, a single cell among them
      west <- ext[1] + ((cols[1] - 1) * (ext[2] - ext[1])) / g$ncols; east <- ext[1] + (cols[2] * (ext[2] - ext[1])) / g$ncols
      north <- ext[4] - ((rows[1] - 1) * (ext[4] - ext[3])) / g$nrows; south <- ext[4] - (rows[2] * (ext[4] - ext[3])) / g$nrows
      b <- region_box(outward(west, FALSE), outward(east, TRUE), outward(south, FALSE), outward(north, TRUE))
      want <- which(C$col >= cols[1] & C$col <= cols[2] & C$row >= rows[1] & C$row <= rows[2])
      expect_identical(which(C$lon >= b$west & C$lon <= b$east & C$lat >= b$south & C$lat <= b$north), want, info = paste(p$id, i))
      expect_true(b$west <= west && b$east >= east && b$south <= south && b$north >= north, info = paste(p$id, i))            # outward: the box as written holds the rectangle as drawn,
      expect_true(max(west - b$west, b$east - east, south - b$south, b$north - north) < 1e-4, info = paste(p$id, i))          # and is larger by less than 0.0001 degrees
    }
  }
  r <- box(real_product(), -84.0834, -83.25, 26.8333, 27.3334)       # what a drag from -84.03, 27.31 to -83.26, 26.88 writes (the browser check)
  expect_true(r$ok); expect_equal(r$n_cells, 60); expect_equal(c(r$window$ncols, r$window$nrows), c(10, 6))
  expect_equal(r$window$extent, c(-87.5 + 41 / 12, -83.25, 25 + 22 / 12, 25 + 28 / 12))
  expect_equal(region_tag(r$region), "box_84.0834W-83.25W_26.8333N-27.3334N")
})

test_that("a download of a box holds the box's data, is named for it, and its check refuses a row from outside", {
  skip_if_not_installed("zip"); skip_if_not_installed("ncdf4")
  p <- square_product(); d <- tmp_folder("data_zip_box")
  s <- export_spec_data(p, "202401", "202402", region = region_box(-82.9, -82.5, 26.25, 26.5), items = c("monthly", "values", "samples", "ascii", "netcdf"))
  expect_true(s$ok); expect_equal(s$name, "mini_data_202401-202402_box_82.9W-82.5W_26.25N-26.5N.zip")
  expect_equal(s$files$grid, "mini_grid_box_82.9W-82.5W_26.25N-26.5N.csv"); expect_equal(s$grids$ascii[2], "ascii/mini_values_202402_box_82.9W-82.5W_26.25N-26.5N.asc")
  expect_equal(s$rows, list(monthly = 2, values = 12, samples = 7, grid = 6))
  expect_match(s$label, "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N$"); expect_equal(utils::tail(s$notes, 1), "The grids hold 3 columns by 2 rows, the region's window.")
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root); ex <- file.path(d, "x"); zip::unzip(f, exdir = ex)
  expect_equal(readLines(file.path(ex, s$grids$ascii[2])), c("NCOLS 3", "NROWS 2", "XLLCORNER -82.875", "YLLCORNER 26.25", "CELLSIZE 0.125", "NODATA_value -3.4e+38", "500 5000 50000", "500000 5000000 0"))
  v <- read_table_csv(file.path(ex, s$files$values)); expect_true(all(v$lon >= -82.9 & v$lon <= -82.5 & v$lat >= 26.25 & v$lat <= 26.5)); expect_setequal(v$cell, c(8, 9, 10, 14, 15, 16))
  t <- read_table_csv(file.path(ex, s$files$monthly)); expect_equal(t$exposure, c(0, 5555500)); expect_equal(t$n_cells, c(6, 6)); expect_equal(t$n_samples, c(1, 6))
  g <- read_netcdf_grid(file.path(ex, s$grids$netcdf)); expect_equal(dim(g$values), c(3, 2, 2)); expect_match(g$attributes$region, "^As given: a bounding box, west -82.9, east -82.5")
  txt <- paste(trimws(readLines(file.path(ex, "README.txt"), encoding = "UTF-8")), collapse = " ")
  expect_true(grepl("As given: a bounding box, west -82.9, east -82.5, south 26.25, north 26.5 (decimal degrees; west of Greenwich is negative).", txt, fixed = TRUE))
  expect_true(grepl("As resolved: 6 grid cells with data, 104 km2, within the rectangle of whole cells from longitude -82.875 to -82.5 and latitude 26.25 to 26.5 (3 columns by 2 rows of the grid).", txt, fixed = TRUE))
  expect_false(grepl("26 shared columns", txt, fixed = TRUE))        # the summary of the bundle is the whole domain's: not compared for a box
  expect_false(grepl("Not among them", txt, fixed = TRUE))           # no sample a rounding step outside an edge
  q <- p; q$samples$lat[which(q$samples$yrmo == "202402")[1]] <- 26.5 + 2^-48   # one sample a floating-point step north of the box: left out, and counted in the README
  expect_equal(region_near_samples(s$region, q, s$months), 1); expect_equal(region_near_samples(s$region, p, s$months), 0)
  sq <- export_spec_data(q, "202401", "202402", region = region_box(-82.9, -82.5, 26.25, 26.5), items = "samples"); expect_equal(sq$rows$samples, 6)
  zip::unzip(export_run_data(q, sq, file.path(d, "q.zip"), root = portal_root), exdir = file.path(d, "q"))
  expect_true(grepl("Not among them: 1 sample stored a rounding step outside an edge of the box (within 0.0000005 degrees of it); a sample belongs to the box by its position as the bundle stores it.",
                    paste(trimws(readLines(file.path(d, "q", "README.txt"), encoding = "UTF-8")), collapse = " "), fixed = TRUE))
  w <- file.path(d, "w"); dir.create(w)                              # the files as written, then one row from outside the box
  write_values_csv(file.path(w, s$files$values), p, s$region, s$months); write_table_csv(grid_table(p, s$region), file.path(w, s$files$grid))
  only <- export_spec_data(p, "202401", "202402", region = region_box(-82.9, -82.5, 26.25, 26.5), items = "values")
  expect_true(export_verify_data(w, p, only)$ok)
  x <- readLines(file.path(w, only$files$values)); x[2] <- "2024-01,2024,01,20,-82.8125,26.1875,0"   # cell 20, south of the box
  con <- file(file.path(w, only$files$values), open = "wb"); writeLines(x, con, sep = "\n"); close(con)
  expect_equal(export_verify_data(w, p, only)$message, paste0(only$files$values, ": a cell outside the region"))
  expect_false(export_spec_data(p, "202402", region = region_box(-83, -82.9, 26, 26.625))$ok)   # a box on land: refused before anything is written
  unlink(d, recursive = TRUE)
})
