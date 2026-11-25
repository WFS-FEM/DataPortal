# The gridded files of a data download (issue #3): the maps of a region as ESRI ASCII grids, one per
# month, and as one NetCDF file on time, latitude and longitude. Both hold the product's values on
# the region's window (the smallest rectangle of whole cells around the region, R/region.R) and are
# missing on land, on water without data and on the window's cells outside the region.
# They are files for a GIS and for analysis, written from the bundle; the Ecospace driver files
# remain the pipeline's.
# The ASCII grids are written and read in base R. The NetCDF file needs the ncdf4 package, which is
# optional: it is loaded inside a write or a read here and nowhere else, and the file is offered
# only where the package is installed (netcdf_available()).
# Each format has its check, which reads a written file back and compares it with the region and
# the product (check_ascii_grid(), check_netcdf_grid()); the check of a download before delivery
# (R/export_data.R) calls them.

ASCII_NODATA <- "-3.4e+38"   # NODATA as the headers of the pipeline's ASCII files print it; a reader takes any value below -1e30 as missing (SCHEMA.md 3.6)
# WGS 84 longitude and latitude (EPSG:4326): as the projection file beside an ESRI grid, and as the well-known text a NetCDF reader takes
WGS84_PRJ <- 'GEOGCS["GCS_WGS_1984",DATUM["D_WGS_1984",SPHEROID["WGS_1984",6378137.0,298.257223563]],PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]]'
WGS84_WKT <- 'GEOGCS["WGS 84",DATUM["WGS_1984",SPHEROID["WGS 84",6378137,298.257223563,AUTHORITY["EPSG","7030"]],AUTHORITY["EPSG","6326"]],PRIMEM["Greenwich",0,AUTHORITY["EPSG","8901"]],UNIT["degree",0.0174532925199433,AUTHORITY["EPSG","9122"]],AUTHORITY["EPSG","4326"]]'
NETCDF_RESERVED <- c("lon", "lat", "time", "cell", "km2", "yrmo", "crs")   # the names the NetCDF file uses beside the product's variable

#' The size of a grid cell in degrees, from the extent in double arithmetic, never from the cellsize
#' string of the header (SCHEMA.md 3.6).
grid_cell_size <- function(product) {
  g <- product$grid; ext <- as.numeric(g$extent)
  c(dx = (ext[2] - ext[1]) / g$ncols, dy = (ext[4] - ext[3]) / g$nrows)
}

#' Are the grid's cells square? An ESRI ASCII grid has one CELLSIZE.
grid_is_square <- function(product) { d <- grid_cell_size(product); abs(d[["dx"]] - d[["dy"]]) <= 1e-9 * d[["dx"]] }

#' Is the grid on WGS 84 longitude and latitude, as the bundle states its CRS?
grid_is_wgs84 <- function(product) identical(product$grid$crs, "EPSG:4326")

#' The values of one month on a region's window: one number per cell of the window in its row-major
#' order (rr$window$cells: north to south, west to east), NA where the cell is not a data cell of
#' the region (land, water without data, a cell of the window outside the region).
window_values <- function(product, rr, month) {
  w <- rr$window
  v <- rep(NA_real_, length(w$cells))
  v[match(rr$cells, w$cells)] <- product$values[rr$cells, month]
  v
}

# ---- ESRI ASCII ----------------------------------------------------------------------------------

#' Why a product's maps cannot be written as ESRI ASCII grids, or NULL when they can: the format has
#' one CELLSIZE, so the cells must be square.
ascii_refusal <- function(product) {
  if (grid_is_square(product)) return(NULL)
  d <- grid_cell_size(product)
  sprintf("ESRI ASCII grids need square cells: the cells of %s are %s by %s degrees", product$name, format(d[["dx"]], digits = 6), format(d[["dy"]], digits = 6))
}

#' The six header lines of an ESRI ASCII grid on a region's window, with the keys of the pipeline's
#' files. The corner and the cell size are printed so that they read back exactly (fmt_num()): the
#' cell size is the grid's own, not the 15-digit string of the pipeline's header.
ascii_header <- function(product, rr) {
  w <- rr$window
  c(sprintf("NCOLS %d", as.integer(w$ncols)), sprintf("NROWS %d", as.integer(w$nrows)),
    paste("XLLCORNER", fmt_num(w$extent[1])), paste("YLLCORNER", fmt_num(w$extent[3])),
    paste("CELLSIZE", fmt_num(grid_cell_size(product)[["dx"]])), paste("NODATA_value", ASCII_NODATA))
}

#' Write one month of a region as an ESRI ASCII grid: the header, then the window's rows from north
#' to south, the values separated by one space, LF line ends, NODATA where the window's cell is not
#' a data cell of the region. The numbers follow the bundle's rule (fmt_num()), so a reader that
#' parses the text as doubles gets the product's values. Stops for a grid whose cells are not square.
write_ascii_grid <- function(file, product, rr, month) {
  no <- ascii_refusal(product)
  if (!is.null(no)) stop(no, call. = FALSE)
  w <- rr$window
  v <- window_values(product, rr, month)
  txt <- fmt_num(v); txt[is.na(v)] <- ASCII_NODATA
  rows <- apply(matrix(txt, nrow = w$nrows, ncol = w$ncols, byrow = TRUE), 1, paste, collapse = " ")
  write_text_file(file, function(con) writeLines(c(ascii_header(product, rr), rows), con, sep = "\n", useBytes = TRUE))
}

#' The projection file beside an ESRI ASCII grid (the grid's name with .prj), which a GIS reads with
#' the grid: written for a grid on WGS 84 longitude and latitude, nothing for another CRS.
#' @return the .prj file, or NULL when none is written.
write_ascii_prj <- function(asc, product) {
  if (!grid_is_wgs84(product)) return(invisible(NULL))
  write_text_file(sub("[.]asc$", ".prj", asc), function(con) writeLines(WGS84_PRJ, con, sep = "\n", useBytes = TRUE))
}

#' Read an ESRI ASCII grid in base R: the six header lines by their keys (in any case), then the
#' values as doubles; a value below -1e30 is missing (SCHEMA.md 3.6).
#' @return list(ncols, nrows, xllcorner, yllcorner, cellsize, nodata, values): the values as one
#'   number per cell in row-major order from the northwest corner, NA where the grid has NODATA.
read_ascii_grid <- function(file) {
  not <- function() stop("Not an ESRI ASCII grid: ", basename(file), call. = FALSE)
  head <- strsplit(trimws(readLines(file, n = 6, warn = FALSE)), "[[:space:]]+")
  if (length(head) < 6 || any(lengths(head) != 2)) not()
  h <- suppressWarnings(as.numeric(vapply(head, `[`, "", 2))); names(h) <- tolower(vapply(head, `[`, "", 1))
  if (!setequal(names(h), c("ncols", "nrows", "xllcorner", "yllcorner", "cellsize", "nodata_value")) || anyNA(h)) not()
  v <- scan(file, what = 0, skip = 6, quiet = TRUE)
  if (length(v) != h[["ncols"]] * h[["nrows"]]) stop(sprintf("%s holds %s values, not %s", basename(file), fmt_n(length(v)), fmt_n(h[["ncols"]] * h[["nrows"]])), call. = FALSE)
  v[v < -1e30] <- NA_real_
  list(ncols = h[["ncols"]], nrows = h[["nrows"]], xllcorner = h[["xllcorner"]], yllcorner = h[["yllcorner"]], cellsize = h[["cellsize"]], nodata = h[["nodata_value"]], values = v)
}

#' The check of one ESRI ASCII grid as written: read back from disk, its header must place the grid
#' on the region's window, cell for cell (the centers rebuilt from the header as written, each
#' looked up in the grid), and its values must be the product's on the region's data cells and
#' missing on every other cell.
#' @return NULL when the file passes, or what is wrong with it, in a few words.
check_ascii_grid <- function(file, product, rr, month) {
  g <- tryCatch(suppressWarnings(read_ascii_grid(file)), error = function(e) NULL)
  if (is.null(g)) return("it does not read as an ESRI ASCII grid")
  w <- rr$window; C <- product$cells
  if (g$ncols != w$ncols || g$nrows != w$nrows) return(sprintf("%s columns by %s rows, not the %s by %s of the region's window", g$ncols, g$nrows, w$ncols, w$nrows))
  lon <- rep(g$xllcorner + (seq_len(g$ncols) - 0.5) * g$cellsize, times = g$nrows)
  lat <- rep(g$yllcorner + (g$nrows - seq_len(g$nrows) + 0.5) * g$cellsize, each = g$ncols)
  at <- cell_at(lon, lat, product$grid)
  if (anyNA(at) || !all(at == w$cells)) return("its header does not place the cells on the region's window")
  if (max(abs(lon - C$lon[w$cells]), abs(lat - C$lat[w$cells])) > 1e-9) return("a center rebuilt from its header is not its cell's")
  has <- !is.na(g$values); want <- w$cells %in% rr$cells
  if (any(has & !want)) return("a value on a cell that is not a data cell of the region")
  if (any(!has & want)) return("a cell of the region without a value")
  if (!same_numbers(g$values[want], unname(product$values[w$cells[want], month]))) return("a value is not the product's")
  NULL
}

# ---- NetCDF --------------------------------------------------------------------------------------

#' Is the ncdf4 package installed? Asked without loading it: the package is loaded inside a NetCDF
#' download only.
netcdf_available <- function() nzchar(system.file(package = "ncdf4"))

#' The name of the product's variable in the NetCDF file: its id, made a plain NetCDF name (letters,
#' digits and underscores, not starting with a digit) and kept apart from the file's other names.
netcdf_name <- function(product) {
  n <- gsub("[^A-Za-z0-9_]", "_", product$id)
  if (grepl("^[0-9]", n)) n <- paste0("v", n)
  if (n %in% NETCDF_RESERVED) paste0(n, "_value") else n
}

#' The cells of a region's window as the NetCDF file lays them out: a matrix by longitude (west to
#' east) and latitude (south to north).
netcdf_cells <- function(rr) {
  w <- rr$window
  matrix(w$cells, nrow = w$ncols, ncol = w$nrows)[, w$nrows:1, drop = FALSE]
}

#' Write the months of a region as one NetCDF file (NetCDF-4, compressed, CF conventions): the
#' product's variable on (time, lat, lon) as doubles, missing (NaN) where the window's cell is not a
#' data cell of the region; beside it the bundle's cell number and the cell's area on (lat, lon),
#' and the month as YYYYMM on time. Longitude and latitude are the bundle's cell centers, taken from
#' grid.csv (centers recomputed from the extent differ in the last digit); latitude runs from south
#' to north. Time is the first day of each month, in days since 1970-01-01. The file carries no date
#' of writing, so the same request writes the same file.
#' @param attributes the global attributes after Conventions: a named list of strings (the title,
#'   the data line, the region, the cautions), written in this order.
#' @param progress   a function(i, n) called after each month, or NULL.
#' @return the file, invisibly.
write_netcdf_grid <- function(file, product, rr, months, attributes = list(), progress = NULL) {
  if (!netcdf_available()) stop("The NetCDF file needs the ncdf4 package: install.packages(\"ncdf4\")", call. = FALSE)
  w <- rr$window; C <- product$cells; nx <- w$ncols; ny <- w$nrows; nt <- length(months)
  cells <- netcdf_cells(rr)
  lon <- C$lon[cells[, 1]]; lat <- C$lat[cells[1, ]]
  if (!all(C$lon[cells] == lon) || !all(C$lat[cells] == rep(lat, each = nx))) stop("grid.csv does not give one longitude per column and one latitude per row", call. = FALSE)
  name <- netcdf_name(product); wgs <- grid_is_wgs84(product)
  d_lon <- ncdf4::ncdim_def("lon", "degrees_east", lon, longname = "longitude of the cell center")
  d_lat <- ncdf4::ncdim_def("lat", "degrees_north", lat, longname = "latitude of the cell center")
  d_time <- ncdf4::ncdim_def("time", "days since 1970-01-01 00:00:00", as.numeric(as.Date(paste0(months, "01"), "%Y%m%d")), calendar = "standard",
                             longname = "time: each step is one calendar month, stamped at its first day")
  vars <- list(ncdf4::ncvar_def(name, product$units, list(d_lon, d_lat, d_time), missval = NaN, prec = "double", compression = 4, chunksizes = c(nx, ny, 1),   # one chunk per month: a reader takes a month without unpacking the others
                                longname = if (is.null(product$layer_name)) product$name else product$layer_name),
               ncdf4::ncvar_def("cell", "1", list(d_lon, d_lat), prec = "integer", compression = 4, longname = "number of the grid cell in the bundle, counted row by row from the northwest corner of the full grid"),
               ncdf4::ncvar_def("km2", "km2", list(d_lon, d_lat), prec = "double", compression = 4, longname = "area of the grid cell"),
               ncdf4::ncvar_def("yrmo", "1", list(d_time), prec = "integer", longname = "year and month as YYYYMM"))
  if (wgs) vars <- c(vars, list(ncdf4::ncvar_def("crs", "", list(), prec = "integer", longname = "WGS 84 longitude and latitude (EPSG:4326)")))
  tmp <- paste0(file, ".part"); nc <- NULL; done <- FALSE
  on.exit(if (!done) { if (!is.null(nc)) try(ncdf4::nc_close(nc), silent = TRUE); unlink(tmp) }, add = TRUE)   # a failed write leaves nothing
  nc <- ncdf4::nc_create(tmp, vars, force_v4 = TRUE)
  att <- function(var, key, value, ...) ncdf4::ncatt_put(nc, var, key, value, ...)
  att("lon", "standard_name", "longitude"); att("lon", "axis", "X")
  att("lat", "standard_name", "latitude"); att("lat", "axis", "Y")
  att("time", "standard_name", "time"); att("time", "axis", "T")
  att(name, "cell_measures", "area: km2")
  att("km2", "standard_name", "cell_area")
  if (wgs) {
    att(name, "grid_mapping", "crs"); att("cell", "grid_mapping", "crs"); att("km2", "grid_mapping", "crs")
    att("crs", "grid_mapping_name", "latitude_longitude")
    att("crs", "longitude_of_prime_meridian", 0, prec = "double"); att("crs", "semi_major_axis", 6378137, prec = "double"); att("crs", "inverse_flattening", 298.257223563, prec = "double")
    att("crs", "crs_wkt", WGS84_WKT); att("crs", "spatial_ref", WGS84_WKT)
  }
  att(0, "Conventions", "CF-1.8")
  for (k in names(attributes)) att(0, k, paste(attributes[[k]], collapse = " "))
  ncdf4::ncvar_put(nc, "cell", cells)
  ncdf4::ncvar_put(nc, "km2", matrix(C$km2[cells], nrow = nx, ncol = ny))
  ncdf4::ncvar_put(nc, "yrmo", as.integer(months))
  for (i in seq_len(nt)) {
    ncdf4::ncvar_put(nc, name, matrix(window_values(product, rr, months[i]), nrow = nx, ncol = ny)[, ny:1, drop = FALSE], start = c(1, 1, i), count = c(nx, ny, 1))
    if (is.function(progress)) progress(i, nt)
  }
  ncdf4::nc_close(nc); done <- TRUE
  if (file.exists(file)) unlink(file)
  if (!file.rename(tmp, file)) { unlink(tmp); stop("Could not write ", file, call. = FALSE) }
  invisible(file)
}

#' Read a NetCDF file written by write_netcdf_grid() back through ncdf4.
#' @return list(name, units, long_name, lon, lat, time (the dates), yrmo, values [lon, lat, time],
#'   cell and km2 [lon, lat], attributes (the global ones), variable (those of the product's
#'   variable), crs (those of the crs variable, or NULL)).
read_netcdf_grid <- function(file) {
  if (!netcdf_available()) stop("Reading a NetCDF file needs the ncdf4 package: install.packages(\"ncdf4\")", call. = FALSE)
  # asked here, before ncdf4 opens the file: on a missing file or one of another kind its library prints its own message to the console
  sig <- if (file.exists(file)) readBin(file, "raw", 4) else raw(0)
  if (!(length(sig) == 4 && (identical(sig, as.raw(c(0x89, 0x48, 0x44, 0x46))) || identical(sig[1:3], charToRaw("CDF"))))) stop("Not a NetCDF file: ", basename(file), call. = FALSE)
  nc <- ncdf4::nc_open(file); on.exit(ncdf4::nc_close(nc), add = TRUE)
  name <- setdiff(names(nc$var), NETCDF_RESERVED)
  if (length(name) != 1 || !all(c("lon", "lat", "time") %in% names(nc$dim)) || !all(c("cell", "km2", "yrmo") %in% names(nc$var))) stop("Not the NetCDF file of a data download: ", basename(file), call. = FALSE)
  since <- ncdf4::ncatt_get(nc, "time", "units")$value
  if (!grepl("^days since ", since)) stop("The time of ", basename(file), " is not in days", call. = FALSE)
  get <- function(v) ncdf4::ncvar_get(nc, v, collapse_degen = FALSE)
  list(name = name, units = nc$var[[name]]$units, long_name = nc$var[[name]]$longname,
       lon = as.numeric(nc$dim$lon$vals), lat = as.numeric(nc$dim$lat$vals),
       time = as.Date(substr(sub("^days since ", "", since), 1, 10)) + as.numeric(nc$dim$time$vals), yrmo = as.vector(get("yrmo")),
       values = get(name), cell = get("cell"), km2 = get("km2"),
       attributes = ncdf4::ncatt_get(nc, 0), variable = ncdf4::ncatt_get(nc, name),
       crs = if ("crs" %in% names(nc$var)) ncdf4::ncatt_get(nc, "crs") else NULL)
}

#' The check of the NetCDF file as written: read back through ncdf4, its coordinates must be the
#' bundle's cell centers on the region's window, each in its own cell, its months the request's, and
#' its values the product's on the region's data cells and missing on every other cell, month by month.
#' @return NULL when the file passes, or what is wrong with it, in a few words.
check_netcdf_grid <- function(file, product, rr, months) {
  g <- tryCatch(suppressWarnings(read_netcdf_grid(file)), error = function(e) NULL)
  if (is.null(g)) return("it does not read as the NetCDF file of a download")
  w <- rr$window; C <- product$cells; nx <- w$ncols; ny <- w$nrows; nt <- length(months)
  if (!identical(as.integer(dim(g$values)), as.integer(c(nx, ny, nt))))
    return(sprintf("%s longitudes, %s latitudes and %s months, not %s, %s and %s", length(g$lon), length(g$lat), length(g$yrmo), nx, ny, nt))
  cells <- as.vector(netcdf_cells(rr)); lon <- rep(g$lon, times = ny); lat <- rep(g$lat, each = nx)
  if (!identical(as.integer(g$cell), as.integer(cells))) return("its cell numbers are not the window's")
  if (!same_numbers(lon, C$lon[cells]) || !same_numbers(lat, C$lat[cells])) return("a coordinate is not the center of its cell")
  at <- cell_at(lon, lat, product$grid)
  if (anyNA(at) || !all(at == cells)) return("a coordinate lies outside its cell")
  if (!identical(as.character(g$yrmo), as.character(months)) || !identical(format(g$time, "%Y%m%d"), paste0(months, "01"))) return("its months are not the request's")
  if (!same_numbers(as.vector(g$km2), C$km2[cells])) return("an area is not its cell's")
  want <- cells %in% rr$cells
  for (i in seq_len(nt)) {
    v <- as.vector(g$values[, , i]); has <- !is.na(v)
    if (any(has & !want)) return("a value on a cell that is not a data cell of the region")
    if (any(!has & want)) return("a cell of the region without a value")
    if (!same_numbers(v[want], unname(product$values[cells[want], months[i]]))) return("a value is not the product's")
  }
  NULL
}
