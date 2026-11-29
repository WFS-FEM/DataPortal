# The tables of a data download (issue #3) on the fixture product: the number rule, the date columns,
# the monthly table of the whole domain against the fixture's own summary (which the fixture maker
# computes separately), the table of the cells, the samples, the cell values written month by month,
# the CSV dialect and the column definitions. The fixture: 20 data cells; February 2024 has the five
# cells 8, 9, 10, 14, 15 at 500, 5,000, 50,000, 500,000 and 5,000,000 and six samples; January 2024
# is zero with one sample.

monthly_names <- c("year_month", "year", "month", "n_cells", "km2_cells", "exposure", "mean", "max_cells", "max_cell", "max_lon", "max_lat",
                   "n_pos", "n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M", "n_ge10k", "km2_ge10k", "n_ge100k", "km2_ge100k", "n_ge1M", "km2_ge1M",
                   "n_samples", "n_samples_water", "n_samples_pos", "s_le1k", "s_1k_10k", "s_10k_100k", "s_100k_1M", "s_gt1M", "s_max",
                   "use", "fit_status", "converged", "viirs_status", "hull_flagged")
# The shared columns of a monthly table and a summary are the same, number for number and text for text.
expect_same_columns <- function(tab, summary, columns) {
  for (k in columns) {
    if (is.numeric(tab[[k]])) expect_identical(as.numeric(tab[[k]]), as.numeric(summary[[k]]), info = k)
    else expect_identical(as.character(tab[[k]]), as.character(summary[[k]]), info = k)
  }
}

test_that("numbers print as the bundle prints them and read back exactly", {
  expect_equal(fmt_num(c(0, 5e6, 232219.96875, NA, 0.1 + 0.2, 1e5, 3782)), c("0", "5000000", "232219.96875", "NA", "0.30000000000000004", "100000", "3782"))
  x <- c(1 / 3, -87.041666666666671, 30.458333333333332, 310492554.24511719, 73.746759457133265, 2^53 + 2, 1e-300, 123456.789, -0.5)
  expect_identical(as.numeric(fmt_num(x)), x)
  expect_equal(fmt_num(numeric(0)), character(0))
})

test_that("the date columns are the month as YYYY-MM, the year, and the month in two digits", {
  d <- date_columns(c("202401", "201809"))
  expect_equal(names(d), c("year_month", "year", "month"))
  expect_equal(d$year_month, c("2024-01", "2018-09")); expect_identical(d$year, c(2024L, 2018L)); expect_identical(d$month, c("01", "09"))
  e <- date_columns(character(0))
  expect_equal(nrow(e), 0); expect_equal(names(e), names(d))
})

test_that("the monthly table of the whole domain has the 37 columns and the fixture's numbers", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  t <- monthly_table(p, rr, c("202401", "202402"))
  expect_equal(names(t), monthly_names); expect_length(names(t), 37)
  expect_equal(nrow(t), 2)
  expect_equal(t$year_month, c("2024-01", "2024-02")); expect_equal(t$month, c("01", "02"))
  expect_equal(t$n_cells, c(20, 20)); expect_equal(t$km2_cells, c(348, 348))
  feb <- t[2, ]
  expect_equal(feb$exposure, 5555500); expect_equal(feb$mean, 5555500 / 20)
  expect_equal(feb$max_cells, 5e6); expect_equal(feb$max_cell, 15)
  expect_identical(c(feb$max_lon, feb$max_lat), c(p$cells$lon[15], p$cells$lat[15]))
  expect_equal(unlist(feb[c("n_pos", "n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M")], use.names = FALSE), c(5, 1, 1, 1, 1, 1))
  expect_equal(unlist(feb[c("n_ge10k", "n_ge100k", "n_ge1M")], use.names = FALSE), c(3, 2, 1))                            # 50,000, 500,000 and 5,000,000; then two; then one
  expect_equal(unlist(feb[c("km2_ge10k", "km2_ge100k", "km2_ge1M")], use.names = FALSE), c(17.3 + 17.4 + 17.4, 17.4 + 17.4, 17.4))   # cells 10, 14 and 15
  expect_equal(unlist(feb[c("n_samples", "n_samples_water", "n_samples_pos", "s_le1k", "s_1k_10k", "s_10k_100k", "s_100k_1M", "s_gt1M")], use.names = FALSE), c(6, 6, 4, 0, 1, 1, 1, 1))
  expect_equal(feb$s_max, 2e6)
  expect_equal(c(feb$use, feb$fit_status, feb$viirs_status), c("hybrid", "fitted", "positive")); expect_true(feb$converged); expect_false(feb$hull_flagged)
  jan <- t[1, ]                                                      # a month of zeros: no maximum cell, one sample at zero
  expect_equal(c(jan$exposure, jan$mean, jan$max_cells, jan$n_pos, jan$n_ge10k, jan$km2_ge10k), rep(0, 6))
  expect_true(all(is.na(c(jan$max_cell, jan$max_lon, jan$max_lat))))
  expect_equal(c(jan$n_samples, jan$n_samples_pos, jan$s_max), c(1, 0, 0))
  expect_equal(c(jan$use, jan$fit_status), c("pred", "none")); expect_true(is.na(jan$converged))
  # the counts are whole numbers, the dates text and integer
  expect_true(all(vapply(t[c("n_cells", "max_cell", "n_pos", "n_le1k", "n_ge10k", "n_samples", "s_gt1M")], is.integer, logical(1))))
  expect_true(is.character(t$month)); expect_true(is.integer(t$year)); expect_true(is.logical(t$converged))
})

test_that("for the whole domain the monthly table equals the bundle's summary in the 26 columns they share", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p); months <- p$viewer_months
  t <- monthly_table(p, rr, months)
  shared <- setdiff(intersect(names(t), names(p$summary)), c("year", "month"))
  expect_length(shared, 26)
  expect_same_columns(t, p$summary[match(months, p$summary$yrmo), ], shared)
  one <- monthly_table(p, rr, "202402")                              # one month is one row of the same table
  feb <- t[2, ]; rownames(feb) <- NULL
  expect_equal(nrow(one), 1); expect_equal(one, feb)
})

test_that("for the whole domain of the real product the monthly table equals the bundle's summary over the whole record", {
  p <- real_product(); rr <- region_resolve(region_domain(), p); months <- p$viewer_months
  t <- monthly_table(p, rr, months)
  expect_equal(names(t), monthly_names)
  expect_equal(nrow(t), length(months))
  shared <- setdiff(intersect(names(t), names(p$summary)), c("year", "month"))
  expect_length(shared, 26)
  expect_same_columns(t, p$summary[match(months, p$summary$yrmo), ], shared)
  expect_true(all(t$n_cells == p$grid$n_domain))
  expect_equal(t$mean, t$exposure / p$grid$n_domain)
  expect_identical(t$max_lon, p$cells$lon[t$max_cell]); expect_identical(t$max_lat, p$cells$lat[t$max_cell])
  expect_true(all(t$km2_ge1M <= t$km2_ge100k & t$km2_ge100k <= t$km2_ge10k))
})

test_that("the same arithmetic over a part of the cells gives that part's metrics", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  rr$cells <- c(8L, 9L); rr$n_cells <- 2L                           # two cells of row 2: 500 and 5,000 in February
  feb <- monthly_table(p, rr, "202402")
  expect_equal(c(feb$n_cells, feb$km2_cells), c(2, 2 * 17.3))
  expect_equal(c(feb$exposure, feb$mean, feb$max_cells, feb$max_cell), c(5500, 2750, 5000, 9))
  expect_equal(c(feb$n_pos, feb$n_le1k, feb$n_1k_10k, feb$n_10k_100k, feb$n_ge10k, feb$km2_ge10k), c(2, 1, 1, 0, 0, 0))
})

test_that("a product without samples has a monthly table without the sample columns", {
  p <- mini_product(); p$samples <- NULL
  t <- monthly_table(p, region_resolve(region_domain(), p), "202402")
  expect_equal(names(t), monthly_names[!grepl("^(n_samples|s_)", monthly_names)])
  expect_equal(names(data_columns(p, "monthly")), names(t))
})

test_that("the table of the cells is the region as resolved, and the samples are the bundle's rows", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  g <- grid_table(p, rr)
  expect_equal(names(g), c("cell", "row", "col", "lon", "lat", "km2", "depth_m", "nearshore"))
  expect_equal(g$cell, which(p$cells$domain)); expect_equal(nrow(g), 20)
  expect_identical(g$lon, p$cells$lon[g$cell]); expect_identical(g$lat, p$cells$lat[g$cell])
  q <- p; q$cells$depth_m <- NULL
  expect_equal(names(grid_table(q, rr)), c("cell", "row", "col", "lon", "lat", "km2", "nearshore"))   # an optional column of the bundle
  s <- samples_table(p, rr, c("202401", "202402"))
  expect_equal(names(s), c("year_month", "year", "month", "cells", "lon", "lat", "cell", "cell_type"))
  expect_equal(nrow(s), 7); expect_equal(s$month, c("01", rep("02", 6)))
  expect_identical(s$cells, p$samples$cells); expect_identical(s$lon, p$samples$lon); expect_identical(s$cell, p$samples$cell)
  expect_equal(s$cell_type, rep("water", 7))                         # the fixture's samples all lie on data cells
  none <- samples_table(p, rr, "202403")
  expect_equal(nrow(none), 0); expect_equal(names(none), names(s))
})

test_that("the type of a sample's cell is given in words: water, coastal, outside", {
  p <- mini_product()
  expect_equal(sample_cell_type(p, c(8L, 7L, NA, 6L, 15L)), c("water", "coastal", "outside", "no_data", "water"))   # a data cell, a land cell, off the grid, water without data
  expect_equal(sample_cell_type(p, integer(0)), character(0))
  q <- p; q$samples$cell[c(2, 3)] <- c(7L, NA); q$samples$water[c(2, 3)] <- c(FALSE, NA)   # a sample in a cell the grid treats as land, and one off the grid
  s <- samples_table(q, region_resolve(region_domain(), q), c("202401", "202402"))
  expect_equal(s$cell_type, c("water", "coastal", "outside", rep("water", 4)))
  expect_false("water" %in% names(s))                                # in place of the bundle's logical column
  t <- monthly_table(q, region_resolve(region_domain(), q), "202402")
  expect_equal(c(t$n_samples, t$n_samples_water), c(6, 4))           # the monthly table counts the samples on a water cell with map values
  real <- real_product()                                             # the real record: the three types, none on water without data
  type <- sample_cell_type(real, real$samples$cell[real$samples$yrmo %in% real$viewer_months])
  expect_equal(as.vector(table(type)[c("water", "coastal", "outside")]), c(137082, 44236, 93))
  expect_identical(type == "water", real$samples$water[real$samples$yrmo %in% real$viewer_months] %in% TRUE)   # the bundle's water flag, in words
  d <- data_columns(real, "samples")[["cell_type"]]
  expect_equal(d, paste("water = the sample's cell is a water cell of the grid and has map values; coastal = the grid treats the cell as land (shoreline, bay and estuary stations):",
                        "no map value there, but the model uses the sample like any other; outside = just off the grid"))
  q$samples$cell[4] <- 6L                                            # a sample on water without data: the definition names the fourth type
  expect_match(data_columns(q, "samples")[["cell_type"]], "; no_data = a water cell of the grid without map values$")
})

test_that("a table is written as CSV without quotes, with LF line ends and NA for missing, and reads back", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("data_tables_csv")
  t <- monthly_table(p, rr, c("202401", "202402"))
  f <- file.path(d, "monthly.csv")
  expect_equal(write_table_csv(t, f), 2)
  expect_equal(list.files(d), "monthly.csv")                        # written beside its name and renamed: nothing else is left
  raw <- readBin(f, "raw", 1e5)
  expect_false(any(raw %in% as.raw(c(13, 34))))                     # no carriage return, no quote
  expect_equal(raw[length(raw)], as.raw(10))                        # the last line ends
  lines <- readLines(f)
  expect_equal(lines[1], paste(monthly_names, collapse = ","))
  expect_length(lines, 3)
  expect_equal(lengths(strsplit(lines, ",", fixed = TRUE)), rep(37, 3))
  expect_match(lines[2], "^2024-01,2024,01,20,"); expect_match(lines[3], "^2024-02,2024,02,20,")
  expect_match(lines[2], ",NA,NA,NA,"); expect_match(lines[2], ",pred,none,NA,no_coverage,FALSE$")   # the missing maximum cell and the missing fit
  expect_match(lines[3], ",2000000,hybrid,fitted,TRUE,positive,FALSE$")
  back <- read_table_csv(f)
  expect_equal(back, t)
  expect_identical(back$month, c("01", "02"))                       # the month stays two digits of text
  expect_error(write_table_csv(data.frame(a = "x,y"), file.path(d, "bad.csv")), "would need quoting")
  expect_error(write_text_file(file.path(d, "x.csv"), function(con) stop("boom")), "Writing failed: x.csv (boom)", fixed = TRUE)
  expect_equal(list.files(d), "monthly.csv")                        # a failed write leaves nothing
  expect_equal(write_table_csv(t[0, ], file.path(d, "empty.csv")), 0)
  expect_equal(readLines(file.path(d, "empty.csv")), paste(monthly_names, collapse = ","))
  unlink(d, recursive = TRUE)
})

test_that("the cell values are written month by month: every data cell with its center, zeros included or left out", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("data_tables_values")
  f <- file.path(d, "values.csv"); seen <- integer(0)
  expect_equal(write_values_csv(f, p, rr, c("202401", "202402"), progress = function(i, n) seen <<- c(seen, i, n)), 40)
  expect_equal(seen, c(1, 2, 2, 2))                                 # one call per month
  expect_equal(list.files(d), "values.csv")
  expect_false(any(readBin(f, "raw", 1e5) %in% as.raw(c(13, 34))))
  lines <- readLines(f)
  expect_equal(lines[1], "year_month,year,month,cell,lon,lat,value")
  expect_length(lines, 41)
  expect_equal(lines[2], "2024-01,2024,01,2,-82.75,26.45,0")        # the first data cell, the first month
  expect_equal(lines[22:24], c("2024-02,2024,02,2,-82.75,26.45,0", "2024-02,2024,02,3,-82.583333333333329,26.45,0", "2024-02,2024,02,4,-82.416666666666671,26.45,0"))
  expect_true(all(c("2024-02,2024,02,8,-82.75,26.35,500", "2024-02,2024,02,15,-82.583333333333329,26.25,5000000") %in% lines))
  x <- read_table_csv(f)
  expect_equal(x$cell, rep(which(p$cells$domain), 2)); expect_identical(x$month, rep(c("01", "02"), each = 20))
  expect_identical(x$lon, p$cells$lon[x$cell]); expect_identical(x$lat, p$cells$lat[x$cell])
  expect_identical(as.numeric(x$value), unname(c(p$values[rr$cells, "202401"], p$values[rr$cells, "202402"])))
  expect_equal(write_values_csv(f, p, rr, c("202401", "202402"), zeros = FALSE), 5)
  expect_equal(readLines(f)[-1], c("2024-02,2024,02,8,-82.75,26.35,500", "2024-02,2024,02,9,-82.583333333333329,26.35,5000",
                                   "2024-02,2024,02,10,-82.416666666666671,26.35,50000", "2024-02,2024,02,14,-82.75,26.25,500000",
                                   "2024-02,2024,02,15,-82.583333333333329,26.25,5000000"))
  expect_equal(write_values_csv(f, p, rr, "202401", zeros = FALSE), 0)   # a month of zeros: the header alone
  expect_equal(readLines(f), "year_month,year,month,cell,lon,lat,value")
  unlink(d, recursive = TRUE)
})

test_that("every column written has its definition, in the order of the file", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  expect_equal(names(data_columns(p, "monthly")), monthly_names)
  expect_equal(names(data_columns(p, "values")), c("year_month", "year", "month", "cell", "lon", "lat", "value"))
  expect_equal(names(data_columns(p, "samples")), names(samples_table(p, rr, "202402")))
  expect_equal(names(data_columns(p, "grid")), names(grid_table(p, rr)))
  d <- data_columns(p, "monthly")
  expect_true(all(nzchar(d))); expect_false(anyNA(d))
  expect_equal(d[["exposure"]], "the sum of cells/L over the region's cells, not weighted by area")
  expect_equal(d[["n_le1k"]], "the cells above zero in the class <= 1k cells/L; the classes are right-closed and sum to n_pos")
  expect_equal(d[["km2_ge100k"]], "their area in km2")
  expect_match(d[["use"]], "^how the month's map was made, the same for every region: hybrid = VIIRS clip, hull footprint added inside the nearshore set; pred = ")
  expect_error(data_columns(p, "maps"), "Unknown table: maps")
})

test_that("every table of a download has a short description: its name, what it is, what a row carries", {
  p <- mini_product()
  d <- data_descriptions(p)
  expect_equal(names(d), c("monthly", "values", "samples", "grid", "region", "ascii", "netcdf"))   # the tables (the region file of a drawn region last), then the grids
  expect_equal(d[["region"]], paste("The region's cells: a drawn region as given. Each cell outlined or shaded, with its number, row and column, its center and its type (water, land or no_data).",
                                    "A land cell has no map value; a land cell on the coast includes the samples taken there. The same file names the region to the command line."))
  expect_equal(d[["ascii"]], "The ESRI ASCII grids: the maps for a GIS. The map of each month on the region's window of whole cells, in cells/L, with NODATA where the region has no data.")
  expect_equal(d[["netcdf"]], paste("The NetCDF file: the maps on time, latitude and longitude. The variable mini in cells/L, missing where the region has no data,",
                                    "with the cell numbers, the cell areas and the months beside it."))
  expect_equal(d[["monthly"]], paste("The monthly table: the time series of the region. Each month's exposure (the sum of the cell values), mean and maximum;",
                                     "the cells above zero by class, and the cells and their area at or above each threshold; the samples taken there; how the map was made."))
  expect_equal(d[["values"]], "The cell values: the maps as a table. The value of each grid cell of the region in each month, in cells/L, with the cell's number and the longitude and latitude of its center.")
  expect_equal(d[["samples"]], paste("The samples: observations, not map values. Each sample taken in the region in these months, with its count in cells/L,",
                                     "its own longitude and latitude, and the grid cell it falls in with that cell's type (water, coastal or outside)."))
  expect_equal(d[["grid"]], paste("The grid cells: the region as resolved. Each grid cell of the region that carries data: its number, row and column,",
                                  "the longitude and latitude of its center, its area, its depth and the nearshore flag. The other tables name a cell by this number."))
  pos <- data_descriptions(p, zeros = FALSE)                         # the values above zero only: said, with what a missing row means
  expect_equal(pos[["values"]], paste("The cell values: the maps as a table, the values above zero only. Each value, in cells/L, with the cell's number and",
                                      "the longitude and latitude of its center; a cell of the region that a month does not list is at zero in that month."))
  expect_identical(pos[c("monthly", "samples", "grid")], d[c("monthly", "samples", "grid")])
  q <- p; q$credit <- list(samples = "Toy samples")                  # the source of the samples, where the product's credit names it
  expect_match(data_descriptions(q)[["samples"]], "Each sample taken in the region in these months (Toy samples), with its count in cells/L", fixed = TRUE)
  q <- p; q$samples <- NULL                                          # what a product does not carry is not described
  expect_equal(names(data_descriptions(q)), c("monthly", "values", "grid", "region", "ascii", "netcdf"))
  expect_false(grepl("sample", data_descriptions(q)[["monthly"]], fixed = TRUE))
  q <- p; q$cells$depth_m <- NULL; q$style$bands <- NULL; q$summary <- q$summary[setdiff(names(q$summary), DATA_METHOD_COLUMNS)]
  expect_equal(data_descriptions(q)[["monthly"]], "The monthly table: the time series of the region. Each month's exposure (the sum of the cell values), mean and maximum; the cells above zero; the samples taken there.")
  expect_match(data_descriptions(q)[["grid"]], "the longitude and latitude of its center, its area and the nearshore flag. The other tables", fixed = TRUE)
  expect_true(all(nchar(d) < 300))                                   # short: three lines of the README at most
})
