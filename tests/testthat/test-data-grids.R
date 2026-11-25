# The gridded files of a data download (issue #3): the ESRI ASCII grid of a month and the NetCDF
# file of a range, written on a region's window, read back and checked, on the fixture product, on
# its variant with square cells (square_product(), helper-source.R) and on the real product. The
# checks are tried on files altered by hand, one fault at a time. The grids inside a download are
# in test-export-data.R.

# A part of the domain as a resolved region, made by hand until the box of step 4: its cells and their window.
part_of <- function(p, cells) {
  rr <- region_resolve(region_domain(), p)
  rr$cells <- as.integer(cells); rr$n_cells <- length(cells); rr$window <- region_window(as.integer(cells), p)
  rr
}
# Replace line `i` of a text file, LF kept.
alter <- function(path, i, text) {
  x <- readLines(path); x[i] <- text
  con <- file(path, open = "wb"); writeLines(x, con, sep = "\n"); close(con)
}
feb_grid <- c("NCOLS 6", "NROWS 5", "XLLCORNER -83", "YLLCORNER 26", "CELLSIZE 0.125", "NODATA_value -3.4e+38",
              "-3.4e+38 0 0 0 0 -3.4e+38", "-3.4e+38 500 5000 50000 0 -3.4e+38", "-3.4e+38 500000 5000000 0 0 -3.4e+38",
              "-3.4e+38 0 0 0 0 -3.4e+38", "-3.4e+38 0 0 0 0 -3.4e+38")

test_that("the cell size comes from the extent, and a grid says whether its cells are square and on WGS 84", {
  p <- mini_product(); q <- square_product()
  expect_equal(grid_cell_size(p), c(dx = 1 / 6, dy = 0.1)); expect_identical(grid_cell_size(q), c(dx = 0.125, dy = 0.125))
  expect_false(grid_is_square(p)); expect_true(grid_is_square(q))
  expect_true(grid_is_square(real_product()))                        # 1/12 degree both ways, from the extent
  expect_equal(ascii_refusal(p), "ESRI ASCII grids need square cells: the cells of Mini are 0.166667 by 0.1 degrees")
  expect_null(ascii_refusal(q))
  expect_true(grid_is_wgs84(p))
  q$grid$crs <- "EPSG:32617"; expect_false(grid_is_wgs84(q))
  expect_identical(as.integer(cell_at(q$samples$lon, q$samples$lat, q$grid)), as.integer(q$samples$cell))   # the variant keeps each sample in its cell
})

test_that("the values of a month on a region's window are missing off the region's data cells", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p)
  v <- window_values(p, rr, "202402")
  expect_length(v, 30)
  expect_equal(which(is.na(v)), which(!p$cells$domain))              # land (column 1) and the water without data (column 6)
  expect_identical(v[p$cells$domain], unname(p$values[p$cells$domain, "202402"]))
  expect_equal(v[c(8, 9, 10, 14, 15)], c(500, 5000, 50000, 500000, 5e6))
  part <- part_of(p, c(8, 9, 15))                                    # rows 2 and 3, columns 2 and 3: cell 14 of the window is not in the region
  expect_equal(part$window$cells, c(8, 9, 14, 15))
  expect_equal(window_values(p, part, "202402"), c(500, 5000, NA, 5e6))
  expect_equal(window_values(p, part, "202401"), c(0, 0, NA, 0))
})

test_that("a month is written as an ESRI ASCII grid on the region's window, and reads back", {
  q <- square_product(); rr <- region_resolve(region_domain(), q); d <- tmp_folder("grids_ascii")
  f <- file.path(d, "mini_values_202402.asc")
  write_ascii_grid(f, q, rr, "202402")
  expect_equal(list.files(d), "mini_values_202402.asc")              # written beside its name and renamed: nothing else is left
  expect_equal(readLines(f), feb_grid)
  raw <- readBin(f, "raw", 1e5)
  expect_false(any(raw == as.raw(13))); expect_equal(raw[length(raw)], as.raw(10))   # LF line ends, the last line ended
  expect_equal(ascii_header(q, rr), feb_grid[1:6])
  g <- read_ascii_grid(f)
  expect_equal(g[c("ncols", "nrows", "xllcorner", "yllcorner", "cellsize", "nodata")], list(ncols = 6, nrows = 5, xllcorner = -83, yllcorner = 26, cellsize = 0.125, nodata = -3.4e+38))
  expect_identical(g$values, window_values(q, rr, "202402"))         # the product's values, missing where the grid has NODATA
  expect_null(check_ascii_grid(f, q, rr, "202402"))
  expect_equal(basename(write_ascii_prj(f, q)), "mini_values_202402.prj")   # the projection file beside the grid
  expect_equal(readLines(file.path(d, "mini_values_202402.prj")), WGS84_PRJ)
  other <- q; other$grid$crs <- "EPSG:32617"
  expect_null(write_ascii_prj(file.path(d, "other.asc"), other)); expect_false(file.exists(file.path(d, "other.prj")))   # no projection file for another CRS
  jan <- file.path(d, "mini_values_202401.asc"); write_ascii_grid(jan, q, rr, "202401")
  expect_equal(readLines(jan)[7:11], rep("-3.4e+38 0 0 0 0 -3.4e+38", 5))   # a month of zeros: zeros on the data cells
  expect_null(check_ascii_grid(jan, q, rr, "202401"))
  p <- mini_product()                                                # the fixture's own cells are not square: refused, nothing written
  expect_error(write_ascii_grid(file.path(d, "no.asc"), p, region_resolve(region_domain(), p), "202402"), "ESRI ASCII grids need square cells: the cells of Mini are 0.166667 by 0.1 degrees", fixed = TRUE)
  expect_false(file.exists(file.path(d, "no.asc")))
  unlink(d, recursive = TRUE)
})

test_that("an ESRI ASCII grid of a part of the domain is cropped to its window", {
  q <- square_product(); part <- part_of(q, c(8, 9, 15)); d <- tmp_folder("grids_ascii_part")
  f <- file.path(d, "part.asc"); write_ascii_grid(f, q, part, "202402")
  expect_equal(readLines(f), c("NCOLS 2", "NROWS 2", "XLLCORNER -82.875", "YLLCORNER 26.25", "CELLSIZE 0.125", "NODATA_value -3.4e+38", "500 5000", "-3.4e+38 5000000"))
  expect_null(check_ascii_grid(f, q, part, "202402"))
  expect_equal(check_ascii_grid(f, q, region_resolve(region_domain(), q), "202402"), "2 columns by 2 rows, not the 6 by 5 of the region's window")   # checked against another region
  one <- part_of(q, 15); g <- file.path(d, "one.asc"); write_ascii_grid(g, q, one, "202402")                                                        # one cell
  expect_equal(readLines(g), c("NCOLS 1", "NROWS 1", "XLLCORNER -82.75", "YLLCORNER 26.25", "CELLSIZE 0.125", "NODATA_value -3.4e+38", "5000000"))
  expect_null(check_ascii_grid(g, q, one, "202402"))
  unlink(d, recursive = TRUE)
})

test_that("the numbers of a grid are printed so that they read back exactly", {
  q <- square_product(); rr <- region_resolve(region_domain(), q); d <- tmp_folder("grids_ascii_digits")
  q$values[8, "202402"] <- 0.1 + 0.2; q$values[9, "202402"] <- 310492554.24511719; q$values[10, "202402"] <- 1e-7
  f <- file.path(d, "digits.asc"); write_ascii_grid(f, q, rr, "202402")
  expect_equal(readLines(f)[8], "-3.4e+38 0.30000000000000004 310492554.24511719 1e-07 0 -3.4e+38")   # 17 digits where 15 do not read back
  expect_identical(read_ascii_grid(f)$values, window_values(q, rr, "202402"))
  expect_null(check_ascii_grid(f, q, rr, "202402"))
  real <- real_product(); rr <- region_resolve(region_domain(), real)   # the real grid: 1/12 degree does not print in 15 digits
  expect_equal(ascii_header(real, rr), c("NCOLS 78", "NROWS 66", "XLLCORNER -87.5", "YLLCORNER 25", "CELLSIZE 0.083333333333333329", "NODATA_value -3.4e+38"))
  unlink(d, recursive = TRUE)
})

test_that("a file that is not an ESRI ASCII grid is refused by the reader", {
  d <- tmp_folder("grids_ascii_bad")
  f <- file.path(d, "bad.asc"); writeLines(feb_grid, f)
  expect_length(read_ascii_grid(f)$values, 30)
  alter(f, 5, "DX 0.125"); expect_error(read_ascii_grid(f), "Not an ESRI ASCII grid: bad.asc")           # a key that is not the format's
  alter(f, 5, "CELLSIZE wide"); expect_error(read_ascii_grid(f), "Not an ESRI ASCII grid: bad.asc")      # a header value that is not a number
  alter(f, 5, "CELLSIZE 0.125"); alter(f, 11, "-3.4e+38 0 0 0 0"); expect_error(read_ascii_grid(f), "bad.asc holds 29 values, not 30")
  writeLines(c("a", "b"), f); expect_error(read_ascii_grid(f), "Not an ESRI ASCII grid: bad.asc")
  unlink(d, recursive = TRUE)
})

test_that("the check of an ESRI ASCII grid refuses a file altered by hand", {
  q <- square_product(); rr <- region_resolve(region_domain(), q); d <- tmp_folder("grids_ascii_tamper")
  f <- file.path(d, "mini_values_202402.asc")
  refused <- function(i, text, month = "202402") { write_ascii_grid(f, q, rr, "202402"); if (!is.null(i)) alter(f, i, text); check_ascii_grid(f, q, rr, month) }
  expect_null(refused(NULL))
  expect_equal(refused(3, "XLLCORNER -82.875"), "its header does not place the cells on the region's window")       # moved one cell to the east
  expect_equal(refused(4, "YLLCORNER 26.125"), "its header does not place the cells on the region's window")        # moved one cell to the north
  expect_equal(refused(5, "CELLSIZE 0.1"), "its header does not place the cells on the region's window")            # another cell size
  expect_equal(refused(3, "XLLCORNER -83.00001"), "a center rebuilt from its header is not its cell's")             # shifted within the cells
  expect_equal(refused(1, "NCOLS 5"), "it does not read as an ESRI ASCII grid")                                     # the size and the values disagree
  expect_equal(refused(7, "7 0 0 0 0 -3.4e+38"), "a value on a cell that is not a data cell of the region")         # a value on land
  expect_equal(refused(7, "-3.4e+38 0 0 0 0 0"), "a value on a cell that is not a data cell of the region")         # a value on water without data
  expect_equal(refused(8, "-3.4e+38 -3.4e+38 5000 50000 0 -3.4e+38"), "a cell of the region without a value")
  expect_equal(refused(8, "-3.4e+38 501 5000 50000 0 -3.4e+38"), "a value is not the product's")
  expect_equal(refused(NULL, month = "202401"), "a value is not the product's")                                     # the grid of another month
  part <- part_of(q, c(8, 9, 15))                                    # a region smaller than its window: a value on the window's other cell
  g <- file.path(d, "part.asc"); write_ascii_grid(g, q, part, "202402"); alter(g, 8, "500000 5000000")
  expect_equal(check_ascii_grid(g, q, part, "202402"), "a value on a cell that is not a data cell of the region")
  expect_equal(check_ascii_grid(file.path(d, "none.asc"), q, rr, "202402"), "it does not read as an ESRI ASCII grid")   # no file
  unlink(d, recursive = TRUE)
})

test_that("the name of the NetCDF variable is the product's id as a plain name, and the cells run west to east and south to north", {
  expect_equal(netcdf_name(list(id = "redtide")), "redtide")
  expect_equal(netcdf_name(list(id = "gag.adult-2")), "gag_adult_2"); expect_equal(netcdf_name(list(id = "9lives")), "v9lives")
  expect_equal(netcdf_name(list(id = "time")), "time_value"); expect_equal(netcdf_name(list(id = "km2")), "km2_value")
  p <- mini_product(); cells <- netcdf_cells(region_resolve(region_domain(), p))
  expect_equal(dim(cells), c(6, 5))
  expect_equal(cells[, 1], 25:30); expect_equal(cells[1, ], c(25, 19, 13, 7, 1)); expect_equal(cells[6, 5], 6)   # the southwest corner first
  expect_equal(netcdf_cells(part_of(p, c(8, 9, 15))), matrix(c(14L, 15L, 8L, 9L), 2, 2))
  expect_identical(netcdf_available(), nzchar(system.file(package = "ncdf4")))
})

test_that("the months of a region are written as one NetCDF file, and read back through ncdf4", {
  skip_if_not_installed("ncdf4")
  p <- mini_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("grids_netcdf"); months <- c("202401", "202402")
  f <- file.path(d, "mini_values_202401-202402.nc"); seen <- integer(0)
  out <- write_netcdf_grid(f, p, rr, months, attributes = list(title = "Mini: the maps", comment = c("One.", "Two.")), progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(out, f); expect_equal(seen, c(1, 2, 2, 2))            # one call per month
  expect_equal(list.files(d), basename(f))                           # written beside its name and renamed: nothing else is left
  expect_equal(rawToChar(readBin(f, "raw", 4)[2:4]), "HDF")          # NetCDF-4 (an HDF5 file)
  g <- read_netcdf_grid(f)
  expect_equal(g$name, "mini"); expect_equal(g$units, "cells/L"); expect_equal(g$long_name, "A toy layer, cells/L")   # the layer's name of layers.csv
  expect_identical(g$lon, p$cells$lon[25:30])                        # the bundle's cell centers, to the last digit, though the cells are not square
  expect_identical(g$lat, rev(p$cells$lat[c(1, 7, 13, 19, 25)]))     # south to north
  expect_equal(g$time, as.Date(c("2024-01-01", "2024-02-01"))); expect_identical(g$yrmo, c(202401L, 202402L))
  expect_equal(dim(g$values), c(6, 5, 2)); expect_equal(dim(g$cell), c(6, 5))
  cells <- netcdf_cells(rr); data <- p$cells$domain[cells]
  expect_identical(as.vector(g$cell), as.vector(cells)); expect_identical(as.vector(g$km2), p$cells$km2[cells])
  for (i in 1:2) {
    v <- as.vector(g$values[, , i])
    expect_identical(v[data], unname(p$values[cells[data], months[i]]))   # the product's doubles
    expect_true(all(is.nan(v[!data])))                               # missing on land and on water without data
  }
  expect_equal(g$values[2:4, 4, 2], c(500, 5000, 50000)); expect_equal(g$values[2:3, 3, 2], c(500000, 5e6))
  expect_equal(g$attributes, list(Conventions = "CF-1.8", title = "Mini: the maps", comment = "One. Two."))
  expect_true(is.nan(g$variable[["_FillValue"]]))
  expect_equal(g$variable[c("units", "long_name", "cell_measures", "grid_mapping")], list(units = "cells/L", long_name = "A toy layer, cells/L", cell_measures = "area: km2", grid_mapping = "crs"))
  expect_equal(g$crs[c("grid_mapping_name", "longitude_of_prime_meridian", "semi_major_axis", "inverse_flattening", "crs_wkt", "spatial_ref")],
               list(grid_mapping_name = "latitude_longitude", longitude_of_prime_meridian = 0, semi_major_axis = 6378137, inverse_flattening = 298.257223563, crs_wkt = WGS84_WKT, spatial_ref = WGS84_WKT))
  nc <- ncdf4::nc_open(f)
  expect_equal(vapply(nc$var[["mini"]]$dim, function(x) x$name, ""), c("lon", "lat", "time"))   # in the file's own order: time, lat, lon
  expect_equal(ncdf4::ncatt_get(nc, "time", "units")$value, "days since 1970-01-01 00:00:00"); expect_equal(ncdf4::ncatt_get(nc, "time", "calendar")$value, "standard")
  expect_equal(c(ncdf4::ncatt_get(nc, "lon", "units")$value, ncdf4::ncatt_get(nc, "lat", "units")$value), c("degrees_east", "degrees_north"))
  expect_equal(c(ncdf4::ncatt_get(nc, "lon", "axis")$value, ncdf4::ncatt_get(nc, "lat", "axis")$value, ncdf4::ncatt_get(nc, "time", "axis")$value), c("X", "Y", "T"))
  expect_equal(nc$var[["mini"]]$prec, "double"); expect_equal(nc$var[["cell"]]$prec, "int")
  ncdf4::nc_close(nc)
  expect_null(check_netcdf_grid(f, p, rr, months))
  again <- file.path(d, "again.nc"); write_netcdf_grid(again, p, rr, months, attributes = list(title = "Mini: the maps", comment = c("One.", "Two.")))
  expect_identical(unname(tools::md5sum(again)), unname(tools::md5sum(f)))   # no date of writing in the file: the same request, the same file
  unlink(d, recursive = TRUE)
})

test_that("a NetCDF file of a part of the domain, of one month, and of a grid on another CRS", {
  skip_if_not_installed("ncdf4")
  p <- mini_product(); d <- tmp_folder("grids_netcdf_part")
  part <- part_of(p, c(8, 9, 15)); f <- file.path(d, "part.nc")
  write_netcdf_grid(f, p, part, "202402")
  g <- read_netcdf_grid(f)
  expect_equal(dim(g$values), c(2, 2, 1))                            # one month keeps its time dimension
  expect_identical(g$lon, p$cells$lon[8:9]); expect_identical(g$lat, p$cells$lat[c(14, 8)])
  expect_equal(g$values[, , 1], matrix(c(NaN, 5e6, 500, 5000), 2, 2))   # cell 14 lies in the window and not in the region
  expect_equal(g$attributes, list(Conventions = "CF-1.8"))
  expect_null(check_netcdf_grid(f, p, part, "202402"))
  col <- part_of(p, c(8, 14)); h <- file.path(d, "column.nc")       # one column of cells
  write_netcdf_grid(h, p, col, c("202401", "202402"))
  expect_equal(dim(read_netcdf_grid(h)$values), c(1, 2, 2)); expect_null(check_netcdf_grid(h, p, col, c("202401", "202402")))
  other <- p; other$grid$crs <- "EPSG:32617"; k <- file.path(d, "other.nc")   # the CRS is stated only where the bundle's is WGS 84
  write_netcdf_grid(k, other, region_resolve(region_domain(), other), "202402")
  o <- read_netcdf_grid(k)
  expect_null(o$crs); expect_false("grid_mapping" %in% names(o$variable))
  expect_null(check_netcdf_grid(k, other, region_resolve(region_domain(), other), "202402"))
  unlink(d, recursive = TRUE)
})

test_that("without ncdf4 the NetCDF file is refused with what to install, and a failed write leaves nothing", {
  p <- mini_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("grids_netcdf_none")
  env <- environment(write_netcdf_grid); real <- env$netcdf_available
  env$netcdf_available <- function() FALSE
  err <- tryCatch(write_netcdf_grid(file.path(d, "no.nc"), p, rr, "202402"), error = conditionMessage)
  got <- tryCatch(read_netcdf_grid(file.path(d, "no.nc")), error = conditionMessage)
  env$netcdf_available <- real
  expect_equal(err, "The NetCDF file needs the ncdf4 package: install.packages(\"ncdf4\")")
  expect_equal(got, "Reading a NetCDF file needs the ncdf4 package: install.packages(\"ncdf4\")")
  expect_length(list.files(d), 0)
  skip_if_not_installed("ncdf4")
  expect_error(write_netcdf_grid(file.path(d, "bad.nc"), p, rr, "209901"))    # a month the product does not hold: the write fails after the file was begun
  expect_length(list.files(d), 0)                                    # and leaves neither the file nor its .part
  unlink(d, recursive = TRUE)
})

test_that("the check of the NetCDF file refuses a file altered by hand", {
  skip_if_not_installed("ncdf4")
  p <- mini_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("grids_netcdf_tamper"); months <- c("202401", "202402")
  f <- file.path(d, "mini.nc")
  refused <- function(var, value, start, count = rep(1, length(start)), asked = months) {
    write_netcdf_grid(f, p, rr, months)
    if (!is.null(var)) { nc <- ncdf4::nc_open(f, write = TRUE); ncdf4::ncvar_put(nc, var, value, start = start, count = count); ncdf4::nc_close(nc) }
    check_netcdf_grid(f, p, rr, asked)
  }
  expect_null(refused(NULL))
  expect_equal(refused("mini", 501, c(2, 4, 2)), "a value is not the product's")                                   # cell 8 in February, 500 in the product
  expect_equal(refused("mini", 7, c(1, 1, 2)), "a value on a cell that is not a data cell of the region")           # land
  expect_equal(refused("mini", 0, c(6, 5, 1)), "a value on a cell that is not a data cell of the region")           # water without data
  expect_equal(refused("mini", NA, c(2, 4, 2)), "a cell of the region without a value")
  expect_equal(refused("yrmo", 202403L, 2), "its months are not the request's")
  expect_equal(refused("time", 19999, 2), "its months are not the request's")                                       # a date that is not the month's first day
  expect_equal(refused("cell", 99L, c(3, 3)), "its cell numbers are not the window's")
  expect_equal(refused("lon", p$cells$lon[25] + 0.01, 1), "a coordinate is not the center of its cell")
  expect_equal(refused("km2", 1, c(3, 3)), "an area is not its cell's")
  expect_equal(refused(NULL, asked = "202402"), "6 longitudes, 5 latitudes and 2 months, not 6, 5 and 1")           # checked against another request
  expect_equal(check_netcdf_grid(f, p, part_of(p, c(8, 9, 15)), months), "6 longitudes, 5 latitudes and 2 months, not 2, 2 and 2")   # and against another region
  writeLines("not a NetCDF file", f); expect_equal(check_netcdf_grid(f, p, rr, months), "it does not read as the NetCDF file of a download")
  expect_equal(check_netcdf_grid(file.path(d, "none.nc"), p, rr, months), "it does not read as the NetCDF file of a download")       # no file
  unlink(d, recursive = TRUE)
})

test_that("the grids of the real product hold the bundle's values on the 3,782 data cells", {
  p <- real_product(); rr <- region_resolve(region_domain(), p); d <- tmp_folder("grids_real")
  f <- file.path(d, "redtide_values_201809.asc"); write_ascii_grid(f, p, rr, "201809")
  expect_null(check_ascii_grid(f, p, rr, "201809"))
  g <- read_ascii_grid(f)
  expect_equal(c(g$ncols, g$nrows), c(78, 66)); expect_equal(sum(!is.na(g$values)), 3782)
  expect_identical(g$cellsize, 1 / 12)                               # the header's cell size reads back to the grid's own
  expect_identical(sum(g$values[which(p$cells$domain)]), sum(p$values[which(p$cells$domain), "201809"]))
  expect_equal(sum(g$values, na.rm = TRUE), p$summary$exposure[p$summary$yrmo == "201809"])
  skip_if_not_installed("ncdf4")
  year <- p$viewer_months[substr(p$viewer_months, 1, 4) == "2018"]
  n <- file.path(d, "redtide_values_201801-201812.nc"); write_netcdf_grid(n, p, rr, year)
  expect_null(check_netcdf_grid(n, p, rr, year))
  h <- read_netcdf_grid(n)
  expect_equal(dim(h$values), c(78, 66, 12)); expect_equal(h$long_name, "Karenia brevis cell concentration, delivered map")
  expect_equal(sum(!is.na(h$values[, , 9])), 3782)
  expect_equal(apply(h$values, 3, sum, na.rm = TRUE), p$summary$exposure[match(year, p$summary$yrmo)])
  expect_lt(file.size(n), 100 * 1024)                                # compressed: twelve maps in well under 100 KB
  unlink(d, recursive = TRUE)
})

test_that("a GIS library reads both formats as the portal wrote them (terra, where it is installed)", {
  skip_if_not_installed("terra")
  q <- square_product(); rr <- region_resolve(region_domain(), q); d <- tmp_folder("grids_terra")
  f <- file.path(d, "mini_values_202402.asc"); write_ascii_grid(f, q, rr, "202402"); write_ascii_prj(f, q)
  r <- suppressWarnings(terra::rast(f))
  expect_equal(unname(as.vector(terra::ext(r))), c(-83, -82.25, 26, 26.625)); expect_equal(terra::res(r), c(0.125, 0.125))
  expect_equal(terra::crs(r, describe = TRUE)$name, "WGS 84")        # from the projection file
  v <- terra::values(r)[, 1]; want <- window_values(q, rr, "202402")
  expect_equal(which(is.na(v)), which(is.na(want))); expect_equal(v[!is.na(v)], want[!is.na(want)])
  skip_if_not_installed("ncdf4")
  n <- file.path(d, "mini_values_202401-202402.nc"); write_netcdf_grid(n, q, rr, c("202401", "202402"))
  s <- suppressWarnings(terra::rast(n, subds = "mini"))
  expect_equal(unname(as.vector(terra::ext(s))), c(-83, -82.25, 26, 26.625)); expect_equal(terra::res(s), c(0.125, 0.125))
  expect_equal(terra::crs(s, describe = TRUE)$code, "4326")
  expect_equal(terra::nlyr(s), 2); expect_equal(as.Date(terra::time(s)), as.Date(c("2024-01-01", "2024-02-01")))
  v <- terra::values(s[[2]])[, 1]                                    # terra's rows run north to south, as the window's
  expect_equal(which(is.na(v)), which(is.na(want))); expect_identical(v[!is.na(v)], want[!is.na(want)])
  rm(r, s); gc()                                                     # release the files before the folder goes
  unlink(d, recursive = TRUE)
})
