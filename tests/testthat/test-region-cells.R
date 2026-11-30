# The drawn region of a data download (issue #3, step 6): a set of grid cells, whatever made it (the
# lasso or the brush of the Data Export page, a file on the command line). A cell is in when it is
# listed; a sample when the grid cell it falls in is listed; every refusal with its reason; the
# region file of its download; and the checks that the data of a drawn region are those of its
# cells. On the fixture with square cells: column 1 (cells 1, 7, 13, 19, 25) is land, column 6
# (6, 12, 18, 24, 30) water without data, the other 20 cells carry data.

free <- function(p, cells) region_resolve(region_cells(cells), p)
md5_text <- function(txt) { f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(txt), f); unname(tools::md5sum(f)) }

test_that("a drawn region is a set of cells: in order, each once, marked by the md5 of its list, and read from the page's field or from a file", {
  r <- region_cells(c(16, 8, 9, 9, 14))
  expect_equal(r$type, "cells"); expect_equal(r$cells, c(8, 9, 14, 16)); expect_null(r$problem)
  expect_equal(r$hash, substr(md5_text("8,9,14,16"), 1, 8)); expect_equal(region_tag(r), paste0("cells_", substr(md5_text("8,9,14,16"), 1, 8)))
  expect_identical(region_cells(c(8L, 9L, 14L, 16L))$hash, r$hash); expect_false(region_cells(c(8, 9, 14))$hash == r$hash)   # the same list, the same mark; another list, another
  expect_equal(region_arg(r), "cells:<file>")
  m <- region_mask(paste(as.integer(1:30 %in% c(8, 9, 14, 16)), collapse = ""), 30)   # the page's field: one character per cell
  expect_equal(m$cells, c(8, 9, 14, 16)); expect_identical(m$hash, r$hash); expect_null(m$problem)
  expect_length(region_mask("", 30)$cells, 0); expect_length(region_mask(NULL, 30)$cells, 0); expect_null(region_mask("", 30)$problem)   # nothing drawn yet
  expect_equal(region_mask("0101", 30)$problem, "The drawn region is not a list of this grid's 30 cells: draw it again")
  expect_equal(region_mask(paste(rep("2", 30), collapse = ""), 30)$problem, "The drawn region is not a list of this grid's 30 cells: draw it again")
  d <- tmp_folder("cells_files")
  writeLines(c("cell,lon,lat", "16,-82.5625,26.3125", "8,-82.8125,26.4375", "9,-82.6875,26.4375", "14,-82.8125,26.3125"), file.path(d, "table.csv"))   # a table with a column cell
  a <- region_parse(paste0("cells:", file.path(d, "table.csv")))
  expect_equal(a$cells, c(8, 9, 14, 16)); expect_equal(a$source, "table.csv"); expect_equal(region_arg(a), "cells:table.csv"); expect_identical(a$hash, r$hash)
  writeLines(c("8, 9", "14", "16"), file.path(d, "numbers.txt"))                      # numbers without a header
  expect_equal(region_parse(paste0("cells:", file.path(d, "numbers.txt")))$cells, c(8, 9, 14, 16))
  expect_equal(as_region(paste0("cells:", file.path(d, "numbers.txt")))$cells, c(8, 9, 14, 16))
  writeLines(c("lon,lat", "1,2"), file.path(d, "other.csv"))
  expect_error(region_parse(paste0("cells:", file.path(d, "other.csv"))), "The file of cells has no column named cell: other.csv", fixed = TRUE)
  expect_error(region_parse(paste0("cells:", file.path(d, "none.csv"))), "No such file of cells: ", fixed = TRUE)
  writeLines(character(0), file.path(d, "empty.txt")); writeLines("cell", file.path(d, "header.csv"))   # a file that lists no cell is refused by its name, not with the page's sentence on the map
  for (f in c("empty.txt", "header.csv")) expect_equal(region_resolve(region_parse(paste0("cells:", file.path(d, f))), square_product())$message, sprintf("The file of cells lists no cell: %s", f))
  unlink(d, recursive = TRUE)
})

test_that("a drawn region holds the cells listed, with data or not; one that cannot be used is refused with its reason", {
  p <- square_product()
  r <- free(p, c(7, 8, 9, 13, 14, 15))                              # two land cells of column 1, four data cells
  expect_true(r$ok); expect_equal(r$inside, c(7L, 8L, 9L, 13L, 14L, 15L)); expect_equal(r$cells, c(8L, 9L, 14L, 15L)); expect_equal(c(r$n_cells, r$n_land, r$n_nodata), c(4, 2, 0))
  expect_equal(c(r$window$ncols, r$window$nrows), c(3, 2)); expect_equal(r$window$extent, c(-83, -82.625, 26.25, 26.5))
  expect_equal(region_label(r), "the drawn region of 6 cells"); expect_equal(region_label(free(p, 8)), "the drawn region of 1 cell")
  expect_equal(r$notes, "2 of its cells lie on land or on water without data: no map value there; the samples taken in them are included.")
  expect_equal(free(p, c(8, 12))$notes, "1 of its cells lies on land or on water without data: no map value there; the samples taken in it are included.")
  expect_length(free(p, c(8, 9))$notes, 0)
  expect_equal(region_given(r), c(sprintf("As given: a drawn region, a list of 6 grid cells; the region file of the download lists them, and %s in the names of the files marks this list.", region_tag(r$region)),
    "The rule: a grid cell is included when it is listed; a sample is included when the grid cell it falls in is listed, so the samples of a coastal station come with its cell, which the grid treats as land."))
  expect_equal(region_holds(r, c(0, 0, 0, 0), c(0, 0, 0, 0), c(8L, 7L, 20L, NA)), c(TRUE, TRUE, FALSE, FALSE))   # a point by its cell, whatever its coordinates; a point off the grid is in no cell
  scattered <- free(p, c(2, 29))                                    # two cells at opposite corners: the window is the rectangle around them
  expect_equal(scattered$cells, c(2L, 29L)); expect_equal(c(scattered$window$ncols, scattered$window$nrows), c(4, 5)); expect_length(scattered$window$cells, 20)
  msg <- function(cells) { q <- free(p, cells); expect_false(q$ok); expect_equal(q$n_cells, 0L); q$message }
  expect_equal(msg(integer(0)), "The drawn region holds no cell yet: outline or shade it on the map")
  expect_equal(msg(c(8, 31)), "The drawn region lists 1 entry that is not a cell of this grid (the cells are the whole numbers from 1 to 30)")
  expect_equal(msg(c(0, 8.5, NA, 9)), "The drawn region lists 3 entries that are not a cell of this grid (the cells are the whole numbers from 1 to 30)")
  expect_equal(msg(c(1, 7, 13)), "The drawn region holds no grid cell with data: its 3 cells lie on land or on water without data")
  expect_equal(msg(12), "The drawn region holds no grid cell with data: its cell lies on land or on water without data")
  expect_equal(region_resolve(region_mask("0101", 30), p)$message, "The drawn region is not a list of this grid's 30 cells: draw it again")
  expect_equal(free(p, 1:30)$cells, region_resolve(region_domain(), p)$cells)   # every cell listed: the whole domain's cells
})

test_that("the samples of a drawn region are those whose grid cell is listed: a coastal station comes with its land cell", {
  p <- square_product(); m <- c("202401", "202402")
  expect_equal(p$samples$cell[region_samples(free(p, c(8, 9)), p, m)], c(9L, 8L, 9L, 9L))        # the samples of cells 8 and 9, in the bundle's order
  expect_length(region_samples(free(p, c(2, 3)), p, m), 0)
  q <- p; q$samples$cell[4] <- 7L; q$samples$lon[4] <- -82.9375                                    # the sample of cell 8 becomes a coastal station, in the land cell beside it
  with <- free(q, c(7, 8, 9)); without <- free(q, c(8, 9))
  expect_equal(q$samples$cell[region_samples(with, q, m)], c(9L, 7L, 9L, 9L)); expect_equal(q$samples$cell[region_samples(without, q, m)], c(9L, 9L, 9L))
  t <- monthly_table(q, with, m); u <- monthly_table(q, without, m)
  expect_equal(t$n_samples, c(1, 3)); expect_equal(u$n_samples, c(1, 2)); expect_equal(t$n_samples_water, c(1, 2)); expect_equal(u$n_samples_water, c(1, 2))   # the coastal station counts as a sample, not as one on water
  expect_identical(t[c("n_cells", "exposure", "n_pos", "max_cell")], u[c("n_cells", "exposure", "n_pos", "max_cell")])                                       # the land cell changes nothing in the map's numbers
  expect_equal(samples_table(q, with, m)$cell_type, c("water", "coastal", "water", "water"))
})

test_that("a drawn region made of the cells of a box holds the box's data: the same cell values, monthly map columns and grids", {
  maps <- c("n_cells", "km2_cells", "exposure", "mean", "max_cells", "max_cell", "max_lon", "max_lat", "n_pos", "n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M", "n_ge10k", "km2_ge10k", "n_ge100k", "km2_ge100k", "n_ge1M", "km2_ge1M")
  for (case in list(list(p = square_product(), box = c(-82.9, -82.5, 26.25, 26.5)), list(p = real_product(), box = c(-83.5, -82, 26.5, 28)))) {
    p <- case$p; b <- case$box; C <- p$cells; m <- utils::tail(p$viewer_months, 24)
    rb <- region_resolve(region_box(b[1], b[2], b[3], b[4]), p)
    rc <- free(p, which(C$lon >= b[1] & C$lon <= b[2] & C$lat >= b[3] & C$lat <= b[4]))             # every cell whose center lies in the box, land among them
    expect_identical(rc$cells, rb$cells, info = p$id); expect_identical(rc$inside, rb$inside, info = p$id); expect_identical(rc$window, rb$window, info = p$id)
    expect_identical(monthly_table(p, rc, m)[maps], monthly_table(p, rb, m)[maps], info = p$id)
    expect_identical(grid_table(p, rc), grid_table(p, rb), info = p$id)
    for (k in m[c(1, length(m))]) expect_identical(window_values(p, rc, k), window_values(p, rb, k), info = paste(p$id, k))
  }
  p <- real_product(); C <- p$cells; rb <- region_resolve(region_box(-83.5, -82, 26.5, 28), p)
  rc <- free(p, which(C$lon >= -83.5 & C$lon <= -82 & C$lat >= 26.5 & C$lat <= 28))
  expect_equal(c(length(rc$inside), rc$n_cells, rc$n_land), c(324, 231, 93)); expect_equal(region_tag(rc$region), "cells_bf74dcc7")
  by_cell <- region_samples(rc, p, p$viewer_months); by_place <- region_samples(rb, p, p$viewer_months)
  expect_equal(length(by_place), 115918)                             # the box takes a sample by its own position; the cells take it by its cell:
  expect_true(all(by_cell %in% which(p$samples$cell %in% rc$inside))); expect_equal(length(by_cell), sum(p$samples$yrmo %in% p$viewer_months & p$samples$cell %in% rc$inside))
  expect_length(setdiff(by_cell, by_place), 0)                       # every sample of the cells lies in the box, and the box's other samples sit on its south or east edge, in the cells beyond it
  on_edge <- p$samples[setdiff(by_place, by_cell), ]
  expect_true(all(on_edge$lat == 26.5 | on_edge$lon == -82)); expect_equal(length(by_place) - length(by_cell), nrow(on_edge))
})

test_that("a download of a drawn region carries its list of cells, is named for it, and its check refuses what is not the region's", {
  skip_if_not_installed("zip"); skip_if_not_installed("ncdf4")
  p <- square_product(); d <- tmp_folder("data_zip_cells")
  p$samples$cell[4] <- 7L; p$samples$lon[4] <- -82.9375               # a coastal station in the land cell 7
  r <- region_cells(c(7, 8, 9, 13, 14, 15)); tag <- region_tag(r)
  s <- export_spec_data(p, "202401", "202402", region = r, items = c("monthly", "values", "samples", "ascii", "netcdf"))
  expect_true(s$ok); expect_equal(s$name, sprintf("mini_data_202401-202402_%s.zip", tag))
  expect_equal(s$files$region, sprintf("mini_region_%s.csv", tag)); expect_equal(s$files$grid, sprintf("mini_grid_%s.csv", tag)); expect_equal(names(s$files), c("monthly", "values", "samples", "grid", "region"))
  expect_equal(s$rows, list(monthly = 2, values = 8, samples = 6, grid = 4, region = 6))
  expect_equal(s$label, "5 CSV files, 2 ESRI ASCII grids and 1 NetCDF file in one zip: the monthly table, the cell values, the samples, the grid cells, the region's cells and the maps of Jan 2024 to Feb 2024, 4 grid cells in the drawn region of 6 cells")
  expect_equal(s$notes[1], "2 of its cells lie on land or on water without data: no map value there; the samples taken in them are included.")
  expect_null(export_spec_data(p, "202402", region = region_box(-82.9, -82.5, 26.25, 26.5))$files$region); expect_null(export_spec_data(p, "202402")$files$region)   # a box and the whole domain carry no region file
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root); ex <- file.path(d, "x"); zip::unzip(f, exdir = ex)
  expect_setequal(list.files(ex, recursive = TRUE), c(unlist(s$files, use.names = FALSE), unlist(s$grids, use.names = FALSE), "README.txt"))
  q <- read_table_csv(file.path(ex, s$files$region))
  expect_equal(names(q), c("cell", "row", "col", "lon", "lat", "cell_type")); expect_equal(q$cell, c(7, 8, 9, 13, 14, 15)); expect_equal(q$cell_type, c("land", "water", "water", "land", "water", "water"))
  expect_equal(q$lon[1:2], c(-82.9375, -82.8125)); expect_equal(read_table_csv(file.path(ex, s$files$grid))$cell, c(8, 9, 14, 15))
  expect_equal(readLines(file.path(ex, s$grids$ascii[2])), c("NCOLS 3", "NROWS 2", "XLLCORNER -83", "YLLCORNER 26.25", "CELLSIZE 0.125", "NODATA_value -3.4e+38", "-3.4e+38 500 5000", "-3.4e+38 500000 5000000"))
  t <- read_table_csv(file.path(ex, s$files$monthly)); expect_equal(t$exposure, c(0, 5505500)); expect_equal(t$n_samples, c(1, 5)); expect_equal(t$n_samples_water, c(1, 4))
  expect_equal(read_table_csv(file.path(ex, s$files$samples))$cell_type, c("water", "water", "water", "coastal", "water", "water"))
  txt <- paste(trimws(readLines(file.path(ex, "README.txt"), encoding = "UTF-8")), collapse = " ")
  for (x in c(sprintf("As given: a drawn region, a list of 6 grid cells; the region file of the download lists them, and %s in the names of the files marks this list.", tag),
              "As resolved: 4 grid cells with data, 69 km2, within the rectangle of whole cells from longitude -83 to -82.625 and latitude 26.25 to 26.5 (3 columns by 2 rows of the grid).",
              sprintf("mini_region_%s.csv: a row per grid cell of the region as given, 6 rows", tag), sprintf("mini_grid_%s.csv: a row per grid cell of the region with data, 4 rows", tag),
              "The region's file lists its 6 cells, each with its center and its type; those of type water are the cells of the grid table.",
              "The samples table holds 6 rows: the bundle's samples of the region in these months, each in the region by the grid cell it falls in.",   # the check names the rule of a drawn region
              "cell_type: water = a water cell of the grid with map values, a row of the grid table; land = a cell the grid treats as land: no map value, and a sample taken in it is a coastal station; no_data = a water cell of the grid without map values"))
    expect_true(grepl(x, txt, fixed = TRUE), info = x)
  expect_match(read_netcdf_grid(file.path(ex, s$grids$netcdf))$attributes$region, "^As given: a drawn region, a list of 6 grid cells")
  bx <- export_spec_data(p, "202401", "202402", region = region_box(-82.9, -82.5, 26.25, 26.5), items = "samples")   # a box takes a sample by its own position, and its check says so
  eb <- file.path(d, "xb"); zip::unzip(export_run_data(p, bx, file.path(d, bx$name), root = portal_root), exdir = eb)
  expect_true(grepl("each in the region by its own coordinates.", paste(trimws(readLines(file.path(eb, "README.txt"), encoding = "UTF-8")), collapse = " "), fixed = TRUE))
  # the same region from its own region file, as the command line takes it: the same files, the README's line on the file aside
  again <- export_spec_data(p, "202401", "202402", region = region_parse(paste0("cells:", file.path(ex, s$files$region))), items = c("monthly", "values", "samples", "ascii", "netcdf"))
  expect_equal(again$name, s$name); g <- export_run_data(p, again, file.path(d, "again.zip"), root = portal_root)
  key <- function(z) { l <- zip::zip_list(z); l <- l[l$filename != "README.txt" & !grepl("[.]nc$", l$filename), ]; l <- l[order(l$filename), ]; paste(l$filename, l$uncompressed_size, l$crc32) }   # the README and the NetCDF file's attributes name the file the list was read from
  expect_identical(key(g), key(f)); expect_length(key(f), length(unlist(s$files)) + length(unlist(s$grids)) - 1)
  # the check: the files as written pass; a cell dropped from the region file, a changed type, and a value on a cell that is not listed do not
  w <- file.path(d, "w"); dir.create(w); only <- export_spec_data(p, "202401", "202402", region = r, items = "values")
  write_values_csv(file.path(w, only$files$values), p, only$region, only$months); write_table_csv(grid_table(p, only$region), file.path(w, only$files$grid)); write_table_csv(region_table(p, only$region), file.path(w, only$files$region))
  expect_true(export_verify_data(w, p, only)$ok)
  rewrite <- function(file, change) { x <- readLines(file.path(w, file)); x <- change(x); con <- file(file.path(w, file), open = "wb"); writeLines(x, con, sep = "\n"); close(con) }
  keep <- readLines(file.path(w, only$files$region))
  rewrite(only$files$region, function(x) x[-2]); expect_equal(export_verify_data(w, p, only)$message, paste0(only$files$region, ": its cells are not the region's"))
  rewrite(only$files$region, function(x) sub("land$", "water", keep)); expect_equal(export_verify_data(w, p, only)$message, paste0(only$files$region, ": a type is not its cell's"))
  rewrite(only$files$region, function(x) sub("^8,2,2,-82.8125", "8,2,2,-82.75", keep)); expect_equal(export_verify_data(w, p, only)$message, paste0(only$files$region, ": a cell is not at its place on the grid"))
  rewrite(only$files$region, function(x) keep); expect_true(export_verify_data(w, p, only)$ok)
  rewrite(only$files$values, function(x) { x[2] <- "2024-01,2024,01,10,-82.5625,26.4375,0"; x }); expect_equal(export_verify_data(w, p, only)$message, paste0(only$files$values, ": a cell outside the region"))
  expect_false(export_spec_data(p, "202402", region = region_cells(c(1, 7)))$ok)   # land alone: refused before anything is written
  unlink(d, recursive = TRUE)
})
