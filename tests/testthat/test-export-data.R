# The data downloads (issue #3) on the fixture product: the request specification and its limit, the
# zip with its tables and its README, and the check before delivery with what it refuses (the files
# of a download altered by hand, one fault at a time). The numbers of the real product are in
# docs/issue3_part3-data-portal/README.md.

# The fixture product with a credit, so the README has the three footer lines.
data_credit <- list(by = "Made by A and B.", samples = "Toy samples", sources = c("One", "Two"), funding = "Supported by C.")
credit_product <- function() { p <- mini_product(); p$credit <- data_credit; p }
# The files of a specification in a fresh folder, as export_run_data() writes them, unchecked and unzipped.
written <- function(p, s, name) {
  d <- tmp_folder(name)
  if ("monthly" %in% s$items) write_table_csv(monthly_table(p, s$region, s$months), file.path(d, s$files$monthly))
  if ("values" %in% s$items) write_values_csv(file.path(d, s$files$values), p, s$region, s$months, zeros = s$zeros)
  if ("samples" %in% s$items) write_table_csv(samples_table(p, s$region, s$months), file.path(d, s$files$samples))
  write_table_csv(grid_table(p, s$region), file.path(d, s$files$grid))
  if ("ascii" %in% s$items) {
    dir.create(file.path(d, "ascii"))
    for (i in seq_along(s$months)) { f <- file.path(d, s$grids$ascii[i]); write_ascii_grid(f, p, s$region, s$months[i]); write_ascii_prj(f, p) }
  }
  if ("netcdf" %in% s$items) write_netcdf_grid(file.path(d, s$grids$netcdf), p, s$region, s$months, attributes = netcdf_attributes(p, s))
  d
}
# Replace one line of a file (it must occur once), or drop it when `to` is NULL; LF kept.
rewrite <- function(path, from, to) {
  x <- readLines(path); stopifnot(sum(x == from) == 1)
  x <- if (is.null(to)) x[x != from] else replace(x, x == from, to)
  con <- file(path, open = "wb"); writeLines(x, con, sep = "\n"); close(con)
}

test_that("the limit of a data download comes from the code or the preset", {
  expect_equal(export_limits_data()$max_rows, DATA_MAX_ROWS)
  expect_equal(export_limits_data(list(export = list(max_months = c(map = 1))))$max_rows, DATA_MAX_ROWS)
  expect_equal(export_limits_data(list(export = list(max_rows = 500)))$max_rows, 500)
  expect_equal(export_limits_data(list(export = list(max_rows = "many")))$max_rows, DATA_MAX_ROWS)
  expect_equal(export_limits(list(export = list(max_rows = 500)))$max_months, EXPORT_MAX_MONTHS)   # the months of the figures are untouched
})

test_that("export_spec_data names the download, says what it holds and counts its rows", {
  p <- mini_product()
  s <- export_spec_data(p, "202401", "202402", items = c("values", "monthly", "samples"))
  expect_true(s$ok); expect_equal(s$what, "data"); expect_true(s$zip); expect_true(s$zeros)
  expect_equal(s$items, c("monthly", "values", "samples"))          # in the order of the page, whatever the order asked
  expect_equal(s$months, c("202401", "202402")); expect_equal(s$n, 2)
  expect_equal(s$rows, list(monthly = 2, values = 40, samples = 7, grid = 20))
  expect_equal(s$files, list(monthly = "mini_monthly_202401-202402.csv", values = "mini_values_202401-202402.csv", samples = "mini_samples_202401-202402.csv", grid = "mini_grid.csv"))
  expect_equal(s$name, "mini_data_202401-202402.zip")
  expect_equal(s$label, "4 CSV files in one zip: the monthly table, the cell values, the samples and the grid cells of Jan 2024 to Feb 2024, 20 grid cells in the whole domain")
  expect_equal(s$notes, c("The cell values hold 40 rows (20 cells x 2 months).", "The samples table holds 7 rows."))
  expect_equal(s$n_steps, 7)                                        # three tables, the cell values in two months, then the check and the zip
  expect_s3_class(s$region, "region_resolved")
  one <- export_spec_data(p, "202402")
  expect_equal(one$items, "monthly"); expect_equal(one$name, "mini_data_202402.zip")
  expect_equal(one$files, list(monthly = "mini_monthly_202402.csv", grid = "mini_grid.csv"))
  expect_equal(one$label, "2 CSV files in one zip: the monthly table and the grid cells of February 2024, 20 grid cells in the whole domain")
  expect_equal(one$n_steps, 4); expect_length(one$notes, 0)
  pos <- export_spec_data(p, "202401", "202402", items = "values", zeros = FALSE)
  expect_false(pos$zeros); expect_equal(pos$rows$values, 5); expect_equal(pos$files$values, "mini_values_202401-202402_positive.csv")
  expect_equal(pos$notes, "The cell values hold 5 rows (the values above zero).")
  expect_equal(export_spec_data(p, "202402", items = "values")$notes, "The cell values hold 20 rows (20 cells x 1 month).")   # one month, said in the singular
  expect_equal(c(count_of(1, "row"), count_of(0, "row"), count_of(1898564, "row")), c("1 row", "0 rows", "1,898,564 rows"))
  rr <- region_resolve(region_domain(), p)                          # a region already resolved is taken as it is
  expect_identical(export_spec_data(p, "202402", region = rr)$region, rr)
  expect_identical(export_spec_data(p, "202402", region = "domain")$region, rr)
})

test_that("a data request that cannot be made is refused with its reason", {
  p <- mini_product()
  msg <- function(...) { s <- export_spec_data(p, ...); expect_false(s$ok); expect_equal(s$what, "data"); s$message }
  expect_equal(msg("202402", items = character(0)), "Nothing to export: choose a table or a grid")
  expect_equal(msg("202402", items = c("monthly", "maps")), "Unknown item: maps (available: monthly, values, samples, ascii, netcdf)")
  expect_equal(msg("202402", "202401"), "The last month (Jan 2024) is before the first (Feb 2024)")
  expect_equal(msg("199001"), "No map for the first month (199001): the record runs from Jan 2024 to Feb 2024")
  expect_match(msg("202401", "202403"), "^No map for the last month \\(202403\\)")   # a placeholder month is not offered
  lim <- export_limits_data(list(export = list(max_rows = 30)))
  expect_equal(msg("202401", "202402", items = "values", limits = lim),
               "The cell values would hold 40 rows (20 cells x 2 months); a download holds at most 30: ask for fewer months, a smaller region, or the values above zero only")
  expect_true(export_spec_data(p, "202401", "202402", items = "values", zeros = FALSE, limits = lim)$ok)      # 5 rows above zero
  expect_true(export_spec_data(p, "202402", items = "values", limits = lim)$ok)                               # 20 rows
  expect_true(export_spec_data(p, "202401", "202402", items = c("monthly", "samples"), limits = lim)$ok)      # the limit is on the cell values alone
  tiny <- export_limits_data(list(export = list(max_rows = 3)))
  expect_equal(msg("202401", "202402", items = "values", zeros = FALSE, limits = tiny),
               "The cell values would hold 5 rows (the values above zero); a download holds at most 3: ask for fewer months or a smaller region")
  q <- p; q$samples <- NULL
  s <- export_spec_data(q, "202402", items = "samples"); expect_false(s$ok); expect_equal(s$message, "Mini carries no samples")
})

test_that("two numeric vectors are the same within a relative tolerance, missing in the same places", {
  expect_true(same_numbers(c(1, NA, 0), c(1, NA, 0)))
  expect_false(same_numbers(c(1, NA), c(NA, 1)))
  expect_false(same_numbers(1, 1 + 1e-9)); expect_true(same_numbers(1, 1 + 1e-9, tol = 1e-6))
  expect_false(same_numbers(1:2, 1)); expect_false(same_numbers(0, 1e-300))
  expect_true(same_numbers(numeric(0), numeric(0)))
})

test_that("a data download arrives as one zip: the tables, the grid cells and a README", {
  skip_if_not_installed("zip")
  p <- credit_product(); d <- tmp_folder("data_zip_test")
  s <- export_spec_data(p, "202401", "202402", items = c("monthly", "values", "samples"))
  seen <- integer(0)
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root, progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(seen, as.vector(rbind(1:7, 7)))                      # one call per step, the last after the zip
  expect_equal(basename(f), "mini_data_202401-202402.zip")
  expect_setequal(zip::zip_list(f)$filename, c(unlist(s$files, use.names = FALSE), "README.txt"))
  ex <- file.path(d, "unzipped"); zip::unzip(f, exdir = ex)
  expect_equal(read_table_csv(file.path(ex, s$files$monthly)), monthly_table(p, s$region, s$months))
  expect_equal(nrow(read_table_csv(file.path(ex, s$files$values))), 40)
  expect_equal(read_table_csv(file.path(ex, s$files$samples)), samples_table(p, s$region, s$months))
  expect_equal(read_table_csv(file.path(ex, s$files$grid)), grid_table(p, s$region))
  for (k in names(s$files)) expect_false(any(readBin(file.path(ex, s$files[[k]]), "raw", 1e6) %in% as.raw(c(13, 34))), info = k)   # LF and no quotes
  readme <- readLines(file.path(ex, "README.txt"), encoding = "UTF-8")
  expect_false(any(readBin(file.path(ex, "README.txt"), "raw", 1e5) == as.raw(13)))   # LF endings
  txt <- paste(trimws(readme), collapse = " ")                      # the long lines are wrapped: compared as one text
  expect_equal(readme[1], "Mini: exported data")
  expect_true(grepl(s$label, txt, fixed = TRUE))
  for (h in c("Region", "Months", "Files", "Columns", "Checks", "Before you use the data", "Provenance", "Attribution")) expect_true(h %in% readme, info = h)
  expect_true(all(c("As given: the whole domain.", "January 2024 to February 2024, 2 months.", export_footer(p), bundle_line(p)) %in% readme))
  expect_true(grepl("As resolved: 20 grid cells with data, 348 km2, within the rectangle of whole cells from longitude -83 to -82 and latitude 26 to 26.5 (6 columns by 5 rows of the grid).", txt, fixed = TRUE))
  expect_true(grepl("Not in the tables: 5 land cells and 5 water cells without data (the Atlantic-side box).", txt, fixed = TRUE))
  expect_true(grepl("Samples: 7 in these months; 7 on a water cell with map values, 0 at coastal stations (cells the grid treats as land), 0 just outside the grid.", txt, fixed = TRUE))
  expect_true(grepl("A coastal station (cell_type coastal) lies in a cell the grid treats as land, so the maps have no value in its own cell.", txt, fixed = TRUE))
  expect_true(grepl("mini_values_202401-202402.csv: a row for every cell of the region in every month, 40 rows", txt, fixed = TRUE))
  about <- data_descriptions(p)                                     # under each file, its short description
  for (k in names(s$files)) expect_true(grepl(sprintf(", %s %s", count_of(s$rows[[k]], "row"), about[[k]]), txt, fixed = TRUE), info = k)   # after the file's line, which ends with its rows
  at <- match("  mini_grid.csv: a row per grid cell of the region, 20 rows", readme)
  expect_true(startsWith(readme[at + 1], "    The grid cells: the region as resolved. Each grid cell of the region that carries data:"))
  expect_match(readme[at + 2], "^    [a-z]")                         # a block under its file: the next line keeps the indent
  expect_true(grepl("7 rows The samples: observations, not map values. Each sample taken in the region in these months (Toy samples), with its count in cells/L", txt, fixed = TRUE))
  expect_true(all(nchar(readme) < 100))                             # wrapped: no line of the README reaches 100 characters
  for (k in names(s$files)) {                                       # every column of every file has its definition
    expect_true(paste0("  ", s$files[[k]]) %in% readme, info = k)
    for (col in names(data_columns(p, k))) expect_true(any(startsWith(readme, sprintf("    %s: ", col))), info = paste(k, col))
  }
  expect_true("Before the download was delivered, each file was read back and tested:" %in% readme)
  expect_true(grepl("The table of the grid cells holds the region's 20 cells with data; each center lies in its own cell and in the region.", txt, fixed = TRUE))
  expect_true(grepl("The cell values hold 40 rows: every cell of the region in each of the 2 months", txt, fixed = TRUE))
  expect_true(grepl("the cell values written sum to it; for the whole domain its 26 shared columns equal the bundle's summary.", txt, fixed = TRUE))
  expect_true(grepl("The samples table holds 7 rows: the bundle's samples of the region in these months", txt, fixed = TRUE))
  expect_true(grepl("The maps are model products, not observations", txt, fixed = TRUE))
  expect_true(grepl("a table of more than 1,048,576 rows does not open whole", txt, fixed = TRUE))
  expect_true(any(grepl("Karenia brevis", readme, fixed = TRUE)))   # the attribution, without the paragraph on the status reports
  expect_false(any(grepl("^Red tide status reports", readme)))
  expect_setequal(list.files(d), c(basename(f), "unzipped"))        # nothing else beside the zip, and no temporary folder left
  expect_length(list.files(tempdir(), pattern = "^export_data_"), 0)
  unlink(d, recursive = TRUE)
})

test_that("one month of the monthly table alone, and the cell values above zero only", {
  skip_if_not_installed("zip")
  p <- mini_product(); d <- tmp_folder("data_zip_small")
  s <- export_spec_data(p, "202402")
  seen <- integer(0)
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root, progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(seen, as.vector(rbind(1:4, 4)))
  expect_setequal(zip::zip_list(f)$filename, c("mini_monthly_202402.csv", "mini_grid.csv", "README.txt"))
  zip::unzip(f, files = "README.txt", exdir = d)
  readme <- readLines(file.path(d, "README.txt"), encoding = "UTF-8")
  expect_true("February 2024." %in% readme)
  expect_true("  mini_monthly_202402.csv: one row per month, 1 row" %in% readme)
  expect_false(any(grepl("^Samples: ", readme)))                    # no samples table: no line on them
  expect_true(provenance_line(p) %in% readme)                       # a product without a credit: the data line alone
  z <- export_spec_data(p, "202401", "202402", items = "values", zeros = FALSE)
  g <- export_run_data(p, z, file.path(d, z$name), root = portal_root)
  zip::unzip(g, exdir = file.path(d, "positive"))
  expect_equal(nrow(read_table_csv(file.path(d, "positive", "mini_values_202401-202402_positive.csv"))), 5)
  txt <- paste(trimws(readLines(file.path(d, "positive", "README.txt"), encoding = "UTF-8")), collapse = " ")
  expect_true(grepl("mini_values_202401-202402_positive.csv: a row for every value above zero, 5 rows The cell values: the maps as a table, the values above zero only.", txt, fixed = TRUE))
  expect_true(grepl("The cell values hold 5 rows, the values above zero: each on a cell of the region", txt, fixed = TRUE))
  unlink(d, recursive = TRUE)
})

test_that("a download gives the type of each sample's cell in words: water, coastal, outside", {
  skip_if_not_installed("zip")
  p <- mini_product(); d <- tmp_folder("data_zip_coastal")
  p$samples$lon[2] <- p$cells$lon[7]; p$samples$lat[2] <- p$cells$lat[7]; p$samples$cell[2] <- 7L; p$samples$water[2] <- FALSE   # a station in a cell the grid treats as land
  p$samples$lat[3] <- 26.51; p$samples$cell[3] <- NA; p$samples$water[3] <- NA                                                 # a station just north of the grid
  p$summary$n_samples_water[p$summary$yrmo == "202402"] <- 4L        # the bundle's summary of such a bundle: four of the six on a water cell
  s <- export_spec_data(p, "202401", "202402", items = c("monthly", "samples"))
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root)   # the check passes: the monthly table agrees with the summary
  zip::unzip(f, exdir = d)
  x <- readLines(file.path(d, s$files$samples))
  expect_equal(x[1], "year_month,year,month,cells,lon,lat,cell,cell_type")
  expect_equal(x[2:4], c("2024-01,2024,01,0,-82.583333333333329,26.35,9,water", "2024-02,2024,02,200000,-82.916666666666671,26.35,7,coastal",
                         "2024-02,2024,02,2000000,-82.583333333333329,26.51,NA,outside"))
  expect_equal(read_table_csv(file.path(d, s$files$samples))$cell_type, c("water", "coastal", "outside", rep("water", 4)))
  feb <- read_table_csv(file.path(d, s$files$monthly))[2, ]
  expect_equal(c(feb$n_samples, feb$n_samples_water, feb$n_samples_pos), c(6, 4, 4))   # every sample of the month counts; four lie on a water cell
  txt <- paste(trimws(readLines(file.path(d, "README.txt"), encoding = "UTF-8")), collapse = " ")
  expect_true(grepl("Samples: 7 in these months; 5 on a water cell with map values, 1 at coastal stations (cells the grid treats as land), 1 just outside the grid.", txt, fixed = TRUE))
  expect_true(grepl("cell_type: water = the sample's cell is a water cell of the grid and has map values; coastal = the grid treats the cell as land (shoreline, bay and estuary stations): no map value there, but the model uses the sample like any other; outside = just off the grid", txt, fixed = TRUE))
  expect_true(grepl("n_samples_water: those on a water cell with map values (cell_type water in the samples table)", txt, fixed = TRUE))
  unlink(d, recursive = TRUE)
})

test_that("the check passes on the files as written and says what it tested", {
  p <- mini_product()
  s <- export_spec_data(p, "202401", "202402", items = c("monthly", "values", "samples"))
  d <- written(p, s, "data_check_ok")
  r <- export_verify_data(d, p, s)
  expect_true(r$ok); expect_equal(r$message, ""); expect_length(r$lines, 4)
  only <- export_spec_data(p, "202402")
  expect_length(export_verify_data(written(p, only, "data_check_one"), p, only)$lines, 2)   # the grid cells and the monthly table
  unlink(d, recursive = TRUE)
})

test_that("the check refuses a download whose files do not hold the region's data, one fault at a time", {
  p <- mini_product()
  s <- export_spec_data(p, "202401", "202402", items = c("monthly", "values", "samples"))
  refused <- function(file, from, to, spec = s) {                   # the message of the check after one line of one file is altered
    d <- written(p, spec, "data_check_fault"); rewrite(file.path(d, file), from, to)
    r <- export_verify_data(d, p, spec); unlink(d, recursive = TRUE)
    expect_false(r$ok); expect_length(r$lines, 0)
    r$message
  }
  v <- s$files$values; cell8 <- "2024-02,2024,02,8,-82.75,26.35,500"
  expect_equal(refused(v, cell8, NULL), "mini_values_202401-202402.csv: 39 rows, not 40")
  expect_equal(refused(v, cell8, "2024-03,2024,03,8,-82.75,26.35,500"), "mini_values_202401-202402.csv: a month outside the request")
  expect_equal(refused(v, cell8, "2024-02,2024,01,8,-82.75,26.35,500"), "mini_values_202401-202402.csv: a date column disagrees with year_month")
  expect_equal(refused(v, cell8, "2024-02,2024,02,1,-82.916666666666671,26.45,500"), "mini_values_202401-202402.csv: a cell outside the region")   # a land cell
  expect_equal(refused(v, cell8, "2024-02,2024,02,6,-82.083333333333329,26.45,500"), "mini_values_202401-202402.csv: a cell outside the region")   # water without data
  expect_equal(refused(v, cell8, "2024-02,2024,02,8,-82.76,26.35,500"), "mini_values_202401-202402.csv: a center is not its cell's")
  expect_equal(refused(v, cell8, "2024-02,2024,02,9,-82.583333333333329,26.35,5000"), "mini_values_202401-202402.csv: a cell repeats in a month")
  expect_equal(refused(v, cell8, "2024-02,2024,02,8,-82.75,26.35,501"), "mini_values_202401-202402.csv: a value is not the product's")
  expect_equal(refused(s$files$grid, "29,5,5,-82.25,26.05,17.6,39,FALSE", NULL), "mini_grid.csv: its cells are not the region's")
  expect_equal(refused(s$files$grid, "29,5,5,-82.25,26.05,17.6,39,FALSE", "29,5,5,-82.25,26.06,17.6,39,FALSE"), "mini_grid.csv: a center is not its cell's")
  m <- s$files$monthly; feb <- grep("^2024-02,", readLines(file.path(written(p, s, "data_check_peek"), m)), value = TRUE)
  expect_equal(refused(m, feb, sub(",5555500,", ",5555501,", feb, fixed = TRUE)), "mini_monthly_202401-202402.csv: exposure is not the sum over the region's cells")
  expect_equal(refused(m, feb, sub("^2024-02,2024,02,20,", "2024-02,2024,02,19,", feb)), "mini_monthly_202401-202402.csv: n_cells is not the region's")
  expect_equal(refused(m, feb, NULL), "mini_monthly_202401-202402.csv: its months are not the request's")
  expect_equal(refused(m, feb, sub(",hybrid,", ",pred,", feb, fixed = TRUE)), "mini_monthly_202401-202402.csv: use is not the bundle's")
  smp <- s$files$samples; one <- grep(",2000000,", readLines(file.path(written(p, s, "data_check_peek"), smp)), value = TRUE, fixed = TRUE)
  expect_equal(refused(smp, one, sub(",2000000,", ",2000001,", one, fixed = TRUE)), "mini_samples_202401-202402.csv: a row is not the bundle's")
  expect_equal(refused(smp, one, sub(",water$", ",coastal", one)), "mini_samples_202401-202402.csv: a row is not the bundle's")   # the type of its cell
  expect_equal(refused(smp, one, NULL), "mini_samples_202401-202402.csv: 6 rows, not 7")
  # the values above zero only: a row at zero does not belong
  z <- export_spec_data(p, "202401", "202402", items = "values", zeros = FALSE)
  expect_equal(refused(z$files$values, cell8, "2024-02,2024,02,2,-82.75,26.45,0", spec = z), "mini_values_202401-202402_positive.csv: a value at zero")
  unlink(file.path(tempdir(), "data_check_peek"), recursive = TRUE)
})

test_that("a download that fails its check, or that cannot be made, delivers nothing", {
  skip_if_not_installed("zip")
  p <- mini_product(); d <- tmp_folder("data_zip_refused")
  s <- export_spec_data(p, "202402", items = c("monthly", "values"))
  fails <- function(dir, product, spec) list(ok = FALSE, message = "mini_values_202402.csv: a cell outside the region", lines = character(0))
  expect_error(export_run_data(p, s, file.path(d, s$name), root = portal_root, check = fails),
               "The export failed its own check and was not delivered: mini_values_202402.csv: a cell outside the region", fixed = TRUE)
  expect_error(export_run_data(p, export_spec_data(p, "199001"), file.path(d, "x.zip")), "The export cannot be made: No map for the first month")
  expect_error(export_run_data(p, s, file.path(d, s$name), root = file.path(tempdir(), "no_such_root")), "No ATTRIBUTION.md")
  expect_length(list.files(d), 0)                                   # no zip, and no temporary folder left
  expect_length(list.files(tempdir(), pattern = "^export_data_"), 0)
  unlink(d, recursive = TRUE)
})

test_that("a request for the maps as grids: the names, the line, and what cannot be made", {
  q <- square_product()
  s <- export_spec_data(q, "202401", "202402", items = c("netcdf", "ascii", "monthly"), netcdf = TRUE)
  expect_true(s$ok); expect_equal(s$items, c("monthly", "ascii", "netcdf"))   # the tables, then the grids, whatever the order asked
  expect_equal(s$files, list(monthly = "mini_monthly_202401-202402.csv", grid = "mini_grid.csv"))
  expect_equal(s$grids, list(ascii = c("ascii/mini_values_202401.asc", "ascii/mini_values_202402.asc"), prj = c("ascii/mini_values_202401.prj", "ascii/mini_values_202402.prj"),
                             netcdf = "mini_values_202401-202402.nc"))
  expect_equal(s$label, "2 CSV files, 2 ESRI ASCII grids and 1 NetCDF file in one zip: the monthly table, the grid cells and the maps of Jan 2024 to Feb 2024, 20 grid cells in the whole domain")
  expect_equal(s$notes, "The grids hold 6 columns by 5 rows, the region's window.")
  expect_equal(s$n_steps, 7)                                        # the monthly table, the grid cells, two ASCII grids, the NetCDF file, then the check and the zip
  expect_equal(s$name, "mini_data_202401-202402.zip")               # the name of the zip is the same for any choice of files
  one <- export_spec_data(q, "202402", items = "ascii")
  expect_equal(one$label, "1 CSV file and 1 ESRI ASCII grid in one zip: the grid cells and the maps of February 2024, 20 grid cells in the whole domain")
  expect_equal(one$grids, list(ascii = "ascii/mini_values_202402.asc", prj = "ascii/mini_values_202402.prj")); expect_equal(one$n_steps, 4)
  nc <- export_spec_data(q, "202402", items = "netcdf", netcdf = TRUE)
  expect_equal(nc$label, "1 CSV file and 1 NetCDF file in one zip: the grid cells and the maps of February 2024, 20 grid cells in the whole domain")
  expect_equal(nc$grids, list(netcdf = "mini_values_202402.nc")); expect_equal(nc$n_steps, 4)
  other <- q; other$grid$crs <- "EPSG:32617"
  expect_null(export_spec_data(other, "202402", items = "ascii")$grids$prj)   # a projection file only where the bundle's CRS is WGS 84
  expect_length(export_spec_data(q, "202402")$grids, 0)             # the tables alone: no grids
  no <- export_spec_data(q, "202402", items = "netcdf", netcdf = FALSE)       # where ncdf4 is not installed
  expect_false(no$ok); expect_equal(no$message, "The NetCDF file needs the ncdf4 package, which is not installed here: install.packages(\"ncdf4\")")
  expect_true(export_spec_data(q, "202402", items = c("monthly", "ascii"), netcdf = FALSE)$ok)   # the rest is made without it
  p <- mini_product()                                               # the fixture's own cells are 1/6 by 1/10 degree
  sq <- export_spec_data(p, "202402", items = c("monthly", "ascii"))
  expect_false(sq$ok); expect_equal(sq$message, "ESRI ASCII grids need square cells: the cells of Mini are 0.166667 by 0.1 degrees")
  expect_true(export_spec_data(p, "202402", items = "netcdf", netcdf = TRUE)$ok)   # the NetCDF file has no such need
  expect_identical(formals(export_spec_data)$netcdf, quote(netcdf_available()))
})

test_that("a download with the maps as grids: the ASCII grids in their folder, the NetCDF file, and a README that lays them out", {
  skip_if_not_installed("zip"); skip_if_not_installed("ncdf4")
  q <- square_product(); q$credit <- data_credit; d <- tmp_folder("data_zip_grids")
  s <- export_spec_data(q, "202401", "202402", items = c("monthly", "ascii", "netcdf"))
  seen <- integer(0)
  f <- export_run_data(q, s, file.path(d, s$name), root = portal_root, progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(seen, as.vector(rbind(1:7, 7)))                      # one call per step
  expect_setequal(setdiff(zip::zip_list(f)$filename, "ascii/"), c(unlist(s$files, use.names = FALSE), unlist(s$grids, use.names = FALSE), "README.txt"))
  ex <- file.path(d, "unzipped"); zip::unzip(f, exdir = ex)
  expect_equal(readLines(file.path(ex, "ascii", "mini_values_202402.asc")),
               c("NCOLS 6", "NROWS 5", "XLLCORNER -83", "YLLCORNER 26", "CELLSIZE 0.125", "NODATA_value -3.4e+38", "-3.4e+38 0 0 0 0 -3.4e+38", "-3.4e+38 500 5000 50000 0 -3.4e+38",
                 "-3.4e+38 500000 5000000 0 0 -3.4e+38", "-3.4e+38 0 0 0 0 -3.4e+38", "-3.4e+38 0 0 0 0 -3.4e+38"))
  expect_equal(readLines(file.path(ex, "ascii", "mini_values_202401.prj")), WGS84_PRJ)
  g <- read_netcdf_grid(file.path(ex, "mini_values_202401-202402.nc"))
  expect_equal(g$values[2:4, 4, 2], c(500, 5000, 50000)); expect_identical(g$yrmo, c(202401L, 202402L))
  expect_equal(names(g$attributes), c("Conventions", "title", "creator_name", "source", "acknowledgement", "bundle", "region", "comment"))
  expect_equal(g$attributes[c("title", "creator_name", "source", "acknowledgement", "bundle")],
               list(title = "Mini: the maps of January 2024 to February 2024, the whole domain", creator_name = "Made by A and B.", source = provenance_line(q),
                    acknowledgement = "Supported by C.", bundle = bundle_line(q)))
  expect_equal(g$attributes$region, paste("As given: the whole domain. The rule: every grid cell with data is included, and every sample of the bundle in these months.",
                                          "As resolved: 20 grid cells with data, 348 km2, within the rectangle of whole cells from longitude -83 to -82.25 and latitude 26 to 26.625 (6 columns by 5 rows of the grid)."))
  expect_equal(g$attributes$comment, paste(netcdf_comment(q), collapse = " "))
  expect_match(g$attributes$comment, "^The maps are model products, not observations\\. How a month's map was made differs from month to month")
  readme <- readLines(file.path(ex, "README.txt"), encoding = "UTF-8"); txt <- paste(trimws(readme), collapse = " ")
  expect_true(grepl(s$label, txt, fixed = TRUE))
  for (h in c("Files", "Columns", "Grids", "Checks", "Before you use the data")) expect_true(h %in% readme, info = h)
  expect_true("  ascii/mini_values_<yyyymm>.asc: one grid per month, 2 files, each with a .prj" %in% readme)
  expect_true("  mini_values_202401-202402.nc: one file, 2 months on 5 latitudes by 6 longitudes" %in% readme)
  about <- data_descriptions(q)                                     # under each, its short description
  expect_true(grepl(paste("each with a .prj", about[["ascii"]]), txt, fixed = TRUE)); expect_true(grepl(paste("by 6 longitudes", about[["netcdf"]]), txt, fixed = TRUE))
  expect_true(grepl(paste("ESRI ASCII: one text file per month under ascii/. The header gives NCOLS and NROWS (6 by 5), XLLCORNER and YLLCORNER (the southwest corner of the region's window, -83 and 26),",
                          "CELLSIZE (0.125 degrees, printed so that it reads back exactly) and NODATA_value (-3.4e+38). The values follow row by row from north to south, each row from west to east, in cells/L.",
                          "The grid has NODATA on land, on water without data and on the cells of the window outside the region. The .prj beside each grid names WGS 84 longitude and latitude (EPSG:4326)."), txt, fixed = TRUE))
  expect_true(grepl(paste("NetCDF: one file, NetCDF-4 with compression, CF-1.8 conventions. The variable mini(time, lat, lon) holds the maps in cells/L as doubles and is missing (NaN, its _FillValue)",
                          "on land, on water without data and on the cells of the window outside the region. lon and lat are the centers of the cells in decimal degrees (WGS 84, named by the variable crs),",
                          "latitude from south to north."), txt, fixed = TRUE))
  expect_true(grepl(paste("The 2 ESRI ASCII grids: each header places its grid on the region's window, 6 columns by 5 rows, cell for cell; in each the cells with a value are the region's 20,",
                          "with the product's values, and every other cell is NODATA."), txt, fixed = TRUE))
  expect_true(grepl(paste("The NetCDF file, read back through ncdf4: 2 months on 5 latitudes by 6 longitudes; its coordinates are the bundle's cell centers, each in its own cell;",
                          "in every month the cells with a value are the region's 20, with the product's values, and every other cell is missing."), txt, fixed = TRUE))
  expect_true(grepl("Land and the water cells without data are in no table and are missing in the grids.", txt, fixed = TRUE))
  expect_true(grepl("They are not Ecospace driver files: those remain the pipeline's own, on the full grid.", txt, fixed = TRUE))
  expect_true(all(nchar(readme) < 100))
  expect_setequal(list.files(d), c(basename(f), "unzipped")); expect_length(list.files(tempdir(), pattern = "^export_data_"), 0)   # nothing else, and no temporary folder left
  one <- export_spec_data(q, "202402", items = c("ascii", "netcdf"))   # one month: said in the singular
  zip::unzip(export_run_data(q, one, file.path(d, one$name), root = portal_root), files = "README.txt", exdir = file.path(d, "one"))
  readme <- readLines(file.path(d, "one", "README.txt"), encoding = "UTF-8"); txt <- paste(trimws(readme), collapse = " ")
  expect_true("  ascii/mini_values_<yyyymm>.asc: one grid per month, 1 file, each with a .prj" %in% readme)
  expect_true("  mini_values_202402.nc: one file, 1 month on 5 latitudes by 6 longitudes" %in% readme)
  expect_true(grepl("The ESRI ASCII grid: its header places the grid on the region's window, 6 columns by 5 rows, cell for cell; in it the cells with a value are the region's 20,", txt, fixed = TRUE))
  expect_true(grepl("1 month on 5 latitudes by 6 longitudes; its coordinates are the bundle's cell centers, each in its own cell; in the month the cells with a value are the region's 20,", txt, fixed = TRUE))
  none <- export_spec_data(q, "202402")                             # the tables alone: no section on the grids
  zip::unzip(export_run_data(q, none, file.path(d, none$name), root = portal_root), files = "README.txt", exdir = file.path(d, "none"))
  readme <- readLines(file.path(d, "none", "README.txt"), encoding = "UTF-8")
  expect_false("Grids" %in% readme); expect_true("Land and the water cells without data are in no table." %in% readme)
  unlink(d, recursive = TRUE)
})

test_that("the check refuses a download whose grids are not the region's", {
  skip_if_not_installed("ncdf4")
  q <- square_product()
  s <- export_spec_data(q, "202401", "202402", items = c("ascii", "netcdf"))
  d <- written(q, s, "data_check_grids")
  r <- export_verify_data(d, q, s)
  expect_true(r$ok); expect_length(r$lines, 3)                      # the grid cells, the ASCII grids, the NetCDF file
  said <- function() { r <- export_verify_data(d, q, s); expect_false(r$ok); expect_length(r$lines, 0); r$message }
  asc <- file.path(d, "ascii", "mini_values_202402.asc"); row <- "-3.4e+38 500 5000 50000 0 -3.4e+38"
  rewrite(asc, row, "-3.4e+38 501 5000 50000 0 -3.4e+38")
  expect_equal(said(), "ascii/mini_values_202402.asc: a value is not the product's")
  rewrite(asc, "-3.4e+38 501 5000 50000 0 -3.4e+38", "7 500 5000 50000 0 -3.4e+38")
  expect_equal(said(), "ascii/mini_values_202402.asc: a value on a cell that is not a data cell of the region")   # a value on land
  rewrite(asc, "7 500 5000 50000 0 -3.4e+38", row); rewrite(asc, "XLLCORNER -83", "XLLCORNER -82.875")
  expect_equal(said(), "ascii/mini_values_202402.asc: its header does not place the cells on the region's window")
  rewrite(asc, "XLLCORNER -82.875", "XLLCORNER -83")
  expect_true(export_verify_data(d, q, s)$ok)                       # restored: the check passes again
  file.copy(asc, file.path(d, "ascii", "mini_values_202401.asc"), overwrite = TRUE)
  expect_equal(said(), "ascii/mini_values_202401.asc: a value is not the product's")   # the grid of another month under this month's name
  write_ascii_grid(file.path(d, "ascii", "mini_values_202401.asc"), q, s$region, "202401")
  unlink(file.path(d, "ascii", "mini_values_202401.prj"))
  expect_equal(said(), "ascii/mini_values_202401.prj: it is not the projection file of WGS 84")
  write_ascii_prj(file.path(d, "ascii", "mini_values_202401.asc"), q)
  nc <- ncdf4::nc_open(file.path(d, s$grids$netcdf), write = TRUE); ncdf4::ncvar_put(nc, "mini", 7, start = c(1, 1, 2), count = c(1, 1, 1)); ncdf4::nc_close(nc)
  expect_equal(said(), "mini_values_202401-202402.nc: a value on a cell that is not a data cell of the region")
  unlink(file.path(d, s$grids$netcdf))
  expect_equal(said(), "mini_values_202401-202402.nc: it does not read as the NetCDF file of a download")
  unlink(d, recursive = TRUE)
})

test_that("a download of the real product with the maps as grids passes its check", {
  skip_if_not_installed("zip"); skip_if_not_installed("ncdf4")
  p <- real_product(); d <- tmp_folder("data_zip_real_grids")
  s <- export_spec_data(p, "201801", "201812", items = c("monthly", "ascii", "netcdf"))
  expect_true(s$ok); expect_length(s$grids$ascii, 12); expect_equal(s$grids$netcdf, "redtide_values_201801-201812.nc")
  expect_equal(s$notes, "The grids hold 78 columns by 66 rows, the region's window.")
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root)
  expect_length(setdiff(zip::zip_list(f)$filename, "ascii/"), 2 + 24 + 1 + 1)   # two tables, twelve grids with their projection files, the NetCDF file, the README
  zip::unzip(f, files = c("README.txt", s$grids$netcdf, s$grids$ascii[9]), exdir = d)
  txt <- paste(trimws(readLines(file.path(d, "README.txt"), encoding = "UTF-8")), collapse = " ")
  expect_true(grepl("The 12 ESRI ASCII grids: each header places its grid on the region's window, 78 columns by 66 rows, cell for cell; in each the cells with a value are the region's 3,782,", txt, fixed = TRUE))
  expect_true(grepl("CELLSIZE (0.083333333333333329 degrees, printed so that it reads back exactly)", txt, fixed = TRUE))
  g <- read_netcdf_grid(file.path(d, s$grids$netcdf))
  expect_equal(g$attributes$title, "Red Tide Maps: the maps of January 2018 to December 2018, the whole domain")
  expect_equal(g$attributes$source, provenance_line(p)); expect_equal(g$attributes$creator_name, p$credit$by); expect_equal(g$attributes$acknowledgement, p$credit$funding)
  expect_equal(sum(g$values[, , 9], na.rm = TRUE), p$summary$exposure[p$summary$yrmo == "201809"])
  expect_equal(sum(read_ascii_grid(file.path(d, s$grids$ascii[9]))$values, na.rm = TRUE), p$summary$exposure[p$summary$yrmo == "201809"])
  whole <- export_spec_data(p, p$viewer_months[1], utils::tail(p$viewer_months, 1), items = "netcdf")   # the whole record as one NetCDF file: under a megabyte
  h <- export_run_data(p, whole, file.path(d, whole$name), root = portal_root)
  expect_lt(file.size(h), 1024^2)
  unlink(d, recursive = TRUE)
})

test_that("a download of the real product passes its check: a year with every table, and the monthly table of the whole record", {
  skip_if_not_installed("zip")
  p <- real_product(); d <- tmp_folder("data_zip_real")
  vm <- p$viewer_months; year <- utils::tail(vm, 12)
  s <- export_spec_data(p, year[1], year[12], items = c("monthly", "values", "samples"))
  expect_true(s$ok); expect_equal(s$rows$values, 12 * p$grid$n_domain)
  f <- export_run_data(p, s, file.path(d, s$name), root = portal_root)
  expect_setequal(zip::zip_list(f)$filename, c(unlist(s$files, use.names = FALSE), "README.txt"))
  all_months <- export_spec_data(p, vm[1], vm[length(vm)])
  expect_equal(all_months$rows$monthly, length(vm))
  g <- export_run_data(p, all_months, file.path(d, all_months$name), root = portal_root)
  zip::unzip(g, exdir = d)
  t <- read_table_csv(file.path(d, all_months$files$monthly))
  expect_equal(nrow(t), length(vm)); expect_equal(t[[p$total_column]], p$summary[[p$total_column]][match(vm, p$summary$yrmo)])
  whole <- export_spec_data(p, vm[1], vm[length(vm)], items = "values")   # the whole record of the cell values is within the limit, and more than a spreadsheet opens
  expect_true(whole$ok); expect_equal(whole$rows$values, length(vm) * p$grid$n_domain)
  expect_match(whole$notes, "more than a spreadsheet opens \\(1,048,576\\)")
  unlink(d, recursive = TRUE)
})
