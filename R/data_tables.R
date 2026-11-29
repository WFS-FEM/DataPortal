# The tables of a data download (issue #3): the monthly table of a region (one row per month, the
# same columns for every region), the cell values (every data cell of the region in every month),
# the samples of the region and the table of its grid cells; their writer and their column
# definitions. Every table that has months leads with the three date columns of the issue,
# year_month (YYYY-MM), year and month (MM). A column that is the bundle's keeps the bundle's name,
# so the definitions of the bundle's SCHEMA.md carry over; the one exception is in the samples,
# where the bundle's logical column water is given in words as cell_type (sample_cell_type()).
# The metrics of a region are the bundle's arithmetic over the region's data cells (the writer of
# the bundle, RedTideMaps scripts/write_bundle.R): column sums, band_counts() (R/summary.R), `>=`
# for the thresholds, the areas of grid.csv, the first cell on a tie of the maximum. For the whole
# domain they equal the bundle's summary.
# The CSV dialect is the bundle's: no quotes, LF line ends, NA for missing, TRUE and FALSE, and
# numbers printed so that they read back exactly (fmt_num()).

DATA_THRESHOLDS <- c("10k" = 1e4, "100k" = 1e5, "1M" = 1e6)                                   # the thresholds of the area columns (n_ge10k, km2_ge10k, ...), as in the bundle's summary and the key information of the app
DATA_METHOD_COLUMNS <- c("use", "fit_status", "converged", "viirs_status", "hull_flagged")   # how a month's map was made: copied from the bundle's summary, the same for every region
DATA_TEXT_COLUMNS <- c("year_month", "month", "use", "fit_status", "viirs_status", "cell_type")   # the columns read back as text ("09" stays "09")

#' A number as the bundle prints it (SCHEMA.md 3.2): 15 significant digits, 17 where 15 do not read
#' back to the same double; NA as "NA".
fmt_num <- function(x) {
  s <- sprintf("%.15g", x)
  bad <- !is.na(x) & is.finite(x) & (suppressWarnings(as.numeric(s)) != x)
  s[bad] <- sprintf("%.17g", x[bad])
  s[is.na(x)] <- "NA"
  s
}

#' The three date columns that lead a table: year_month "2018-09", year 2018, month "09".
date_columns <- function(yrmo) {
  if (!length(yrmo)) return(data.frame(year_month = character(0), year = integer(0), month = character(0), stringsAsFactors = FALSE))
  data.frame(year_month = month_label(yrmo), year = as.integer(substr(yrmo, 1, 4)), month = substr(yrmo, 5, 6), stringsAsFactors = FALSE)
}

#' The monthly table of a region: one row per month.
#' @param rr     the resolved region (region_resolve()).
#' @param months the months (yrmo), in order.
#' @return a data frame: the date columns; the region's size (n_cells, km2_cells); the total (the
#'   bundle's exposure) with the mean, the maximum and its cell; the cells above zero, by class and
#'   at or above each threshold with their areas; the samples of the region; the columns that say how
#'   the month's map was made. A product without classes or without samples lacks those columns.
monthly_table <- function(product, rr, months) {
  C <- product$cells; cells <- rr$cells; n <- length(cells); nm <- length(months)
  M <- product$values[cells, months, drop = FALSE]
  km2 <- C$km2[cells]
  total <- unname(colSums(M))
  top <- unname(apply(M, 2, max)); at <- cells[unname(apply(M, 2, which.max))]; at[!(top > 0)] <- NA_integer_
  out <- cbind(date_columns(months), n_cells = n, km2_cells = sum(km2))
  out[[product$total_column]] <- total
  out$mean <- total / n
  out[[if ("max_cells" %in% names(product$summary)) "max_cells" else "max_value"]] <- top
  out$max_cell <- at; out$max_lon <- C$lon[at]; out$max_lat <- C$lat[at]
  b <- product$style$bands
  if (is.null(b)) out$n_pos <- as.integer(colSums(M > 0))
  else {
    counts <- matrix(vapply(seq_len(nm), function(j) band_counts(M[, j], b$breaks), numeric(length(b$breaks))), ncol = nm)
    out$n_pos <- as.integer(counts[1, ])
    for (k in seq_along(b$columns)) out[[b$columns[k]]] <- as.integer(counts[k + 1, ])
    for (t in names(DATA_THRESHOLDS)) {
      on <- M >= DATA_THRESHOLDS[[t]]
      out[[paste0("n_ge", t)]] <- as.integer(colSums(on)); out[[paste0("km2_ge", t)]] <- unname(colSums(on * km2))
    }
  }
  S <- product$samples
  if (!is.null(S)) {
    s <- S[region_samples(rr, product, months), , drop = FALSE]
    by <- match(s$yrmo, months); count <- function(keep) tabulate(by[keep], nbins = nm)
    pos <- s$cells > 0
    out$n_samples <- count(rep(TRUE, nrow(s)))
    out$n_samples_water <- count(!is.na(s$cell) & C$domain[s$cell])
    out$n_samples_pos <- count(pos)
    if (!is.null(b)) {
      k <- cut(s$cells[pos], b$breaks, labels = FALSE, include.lowest = TRUE)
      for (j in seq_along(b$sample_columns)) out[[b$sample_columns[j]]] <- tabulate(by[pos][k == j], nbins = nm)
    }
    out$s_max <- NA_real_
    if (nrow(s)) { m <- tapply(s$cells, by, max); out$s_max[as.integer(names(m))] <- as.numeric(m) }
  }
  row <- match(months, product$summary$yrmo)
  for (k in intersect(DATA_METHOD_COLUMNS, names(product$summary))) out[[k]] <- product$summary[[k]][row]
  rownames(out) <- NULL
  out
}

#' The table of a region's grid cells, the region as resolved: the data cells with their place on
#' the grid, their centers, their areas and, where the bundle has them, depth and the nearshore flag.
grid_table <- function(product, rr) {
  out <- product$cells[rr$cells, intersect(c("cell", "row", "col", "lon", "lat", "km2", "depth_m", "nearshore"), names(product$cells)), drop = FALSE]
  rownames(out) <- NULL
  out
}

#' The type of a grid cell in words, for the region file of a drawn region: "water", a water cell of
#' the grid with map values; "land", a cell the grid treats as land (no map value; a sample taken in
#' it is a coastal station, cell_type coastal in the samples table); "no_data", a water cell without
#' map values (the Atlantic-side box).
grid_cell_type <- function(product, cell) {
  C <- product$cells
  ifelse(C$domain[cell], "water", ifelse(C$water[cell], "no_data", "land"))
}

#' The region file of a drawn region: every cell listed, whether it carries data or not, with its
#' place on the grid, its center and its type. The grid table lists the cells with data among them;
#' this file is the region as given, and names it to the command line (scripts/export.R --region
#' cells:<file>).
region_table <- function(product, rr) {
  out <- product$cells[rr$inside, c("cell", "row", "col", "lon", "lat"), drop = FALSE]
  out$cell_type <- grid_cell_type(product, rr$inside)
  rownames(out) <- NULL
  out
}

#' The type of the grid cell a sample falls in, in words, for the samples table of a download:
#' "water", a water cell of the grid with map values; "coastal", a cell the grid treats as land;
#' "outside", off the grid (the bundle's cell is NA); "no_data", a water cell without map values
#' (the Atlantic-side box: the pipeline keeps no sample there, so no row has it today).
#' It replaces the bundle's logical column water (grid.csv$water of the sample's cell), which read
#' as if a quarter of the samples were taken on land. The red tide samples in such cells are
#' shoreline, bay and estuary stations in cells the template gives no depth; the pipeline does not
#' exclude them (RedTideMaps scripts/get_HAB_data.R: the land polygons are "no longer used to
#' exclude points") and fits its model to the samples at their own positions. The word is Holden's
#' choice of 24 Nov 2026; "nearshore" already names the pipeline's nearshore set of water cells
#' (grid.csv$nearshore).
sample_cell_type <- function(product, cell) {
  C <- product$cells
  out <- rep("outside", length(cell)); on <- !is.na(cell)
  out[on] <- ifelse(C$domain[cell[on]], "water", ifelse(C$water[cell[on]], "no_data", "coastal"))
  out
}

#' The samples of a region in the months given: the bundle's rows in the bundle's order, behind the
#' date columns, with the type of each sample's cell in words (sample_cell_type()) in place of the
#' bundle's logical column water.
samples_table <- function(product, rr, months) {
  s <- product$samples[region_samples(rr, product, months), , drop = FALSE]
  out <- cbind(date_columns(s$yrmo), s[, setdiff(names(s), c("yrmo", "year", "month", "water")), drop = FALSE])
  out$cell_type <- sample_cell_type(product, s$cell)
  rownames(out) <- NULL
  out
}

#' Write a text file through a binary connection (LF line ends on every platform), beside its final
#' name and renamed into place, as the figure writers do (R/export.R); a failed write leaves nothing.
#' @param write a function(con) that writes the lines to the connection.
write_text_file <- function(file, write) {
  tmp <- paste0(file, ".part")
  con <- file(tmp, open = "wb")
  err <- tryCatch({ write(con); NULL }, error = function(e) e, finally = close(con))
  if (!is.null(err)) { unlink(tmp); stop("Writing failed: ", basename(file), " (", conditionMessage(err), ")", call. = FALSE) }
  if (file.exists(file)) unlink(file)
  if (!file.rename(tmp, file)) { unlink(tmp); stop("Could not write ", file, call. = FALSE) }
  invisible(file)
}

#' The text of a column in the CSV dialect: doubles by fmt_num(), the rest as R prints them, NA for missing.
csv_field <- function(x) {
  s <- if (is.double(x)) fmt_num(x) else as.character(x)
  s[is.na(x)] <- "NA"
  s
}

#' Write a table as CSV in the dialect of the bundle: a header, no quotes, LF. A field that would
#' need a quote (a comma, a quote, a line break) stops the write: no table here has one.
#' @return invisibly the number of rows.
write_table_csv <- function(df, file) {
  txt <- lapply(df, csv_field)
  if (any(vapply(c(list(names(df)), txt), function(s) any(grepl("[\",\r\n]", s)), logical(1)))) stop("A field of ", basename(file), " would need quoting", call. = FALSE)
  rows <- if (nrow(df)) do.call(paste, c(unname(txt), sep = ",")) else character(0)
  write_text_file(file, function(con) writeLines(c(paste(names(df), collapse = ","), rows), con, sep = "\n", useBytes = TRUE))
  invisible(nrow(df))
}

#' Write the cell values of a region: year_month, year, month, cell, lon, lat, value, a row for every
#' data cell of the region in every month, ordered by month, then by cell. Written month by month, so
#' one month of text is in memory at a time and the progress has a step.
#' @param zeros    keep the cells at zero (the default: every cell); FALSE lists the values above zero only.
#' @param progress a function(i, n) called after each month, or NULL.
#' @return invisibly the number of rows.
write_values_csv <- function(file, product, rr, months, zeros = TRUE, progress = NULL) {
  C <- product$cells; cells <- rr$cells
  key <- paste(cells, fmt_num(C$lon[cells]), fmt_num(C$lat[cells]), sep = ",")
  rows <- 0
  write_text_file(file, function(con) {
    writeLines("year_month,year,month,cell,lon,lat,value", con, sep = "\n")
    for (i in seq_along(months)) {
      m <- months[i]; v <- product$values[cells, m]
      pos <- v > 0; keep <- if (zeros) rep(TRUE, length(v)) else pos
      if (any(keep)) {
        val <- rep("0", length(v)); val[pos] <- fmt_num(v[pos])
        writeLines(paste0(month_label(m), ",", substr(m, 1, 4), ",", substr(m, 5, 6), ",", key[keep], ",", val[keep]), con, sep = "\n", useBytes = TRUE)
        rows <<- rows + sum(keep)
      }
      if (is.function(progress)) progress(i, length(months))
    }
  })
  invisible(rows)
}

#' Read a table written by write_table_csv() or write_values_csv(): the text columns as text (the
#' month "09" stays "09"), the others by their content.
read_table_csv <- function(file) {
  header <- strsplit(readLines(file, n = 1, warn = FALSE), ",", fixed = TRUE)[[1]]
  utils::read.csv(file, colClasses = ifelse(header %in% DATA_TEXT_COLUMNS, "character", NA), na.strings = "NA", stringsAsFactors = FALSE, check.names = FALSE)
}

#' The definitions of the columns of a table, one string per column in the order of the file, for the
#' README of a download. The wording follows the bundle's SCHEMA.md where the column is the bundle's.
#' @param table "monthly", "values", "samples", "grid" or "region" (the region file of a drawn region).
data_columns <- function(product, table) {
  u <- product$units; b <- product$style$bands; total <- product$total_column
  date <- c(year_month = "the month as YYYY-MM", year = "the year", month = "the month of the year in two digits, 01 to 12")
  center <- c(lon = "the longitude of the cell's center in decimal degrees east (west is negative)", lat = "the latitude of the cell's center in decimal degrees north")
  codes <- function(set) { v <- unlist(product$style$codes[[set]]); if (length(v)) paste0(": ", paste(sprintf("%s = %s", names(v), v), collapse = "; ")) else "" }
  switch(table,
    monthly = {
      d <- c(date, n_cells = "the grid cells with data in the region, the same in every row", km2_cells = "their area in km2, the same in every row")
      d[[total]] <- sprintf("the sum of %s over the region's cells, not weighted by area", u)
      d[["mean"]] <- sprintf("%s divided by n_cells: the mean %s over the region's cells, zeros included", total, u)
      d[[if ("max_cells" %in% names(product$summary)) "max_cells" else "max_value"]] <- sprintf("the highest cell value of the month in the region, %s; 0 when the map is zero there", u)
      d <- c(d, max_cell = "the cell of that maximum (the first in cell order on a tie); NA when the map is zero there",
             max_lon = "the longitude of that cell's center; NA with max_cell", max_lat = "the latitude of that cell's center; NA with max_cell",
             n_pos = "the region's cells above zero")
      if (!is.null(b)) {
        d[b$columns] <- sprintf("the cells above zero in the class %s %s", b$labels, u)
        d[[b$columns[1]]] <- paste0(d[[b$columns[1]]], "; the classes are right-closed and sum to n_pos")
        for (t in names(DATA_THRESHOLDS)) { d[[paste0("n_ge", t)]] <- sprintf("the cells at or above %s %s", t, u); d[[paste0("km2_ge", t)]] <- "their area in km2" }
      }
      if (!is.null(product$samples)) {
        d <- c(d, n_samples = "the samples taken in the region that month, zero counts included", n_samples_water = "those on a water cell with map values (cell_type water in the samples table)",
               n_samples_pos = "those with a count above zero")
        if (!is.null(b)) {
          d[b$sample_columns] <- sprintf("the samples above zero in the class %s %s", b$labels, u)
          d[[b$sample_columns[1]]] <- paste0(d[[b$sample_columns[1]]], "; the classes sum to n_samples_pos")
        }
        d[["s_max"]] <- sprintf("the highest count among the month's samples in the region, %s; NA without a sample", u)
      }
      method <- c(use = paste0("how the month's map was made, the same for every region", codes("use")),
                  fit_status = paste0("whether a model was fit that month", codes("fit_status")),
                  converged = "whether the fit converged; NA when no model was fit",
                  viirs_status = paste0("the VIIRS satellite layer of the month", codes("viirs_status")),
                  hull_flagged = "the pipeline's flag on a month served by the sample hulls alone whose footprint spans more than the configured limit; NA for a month without samples")
      c(d, method[intersect(DATA_METHOD_COLUMNS, names(product$summary))])
    },
    values = c(date, cell = "the number of the grid cell (the grid table lists the cells)", center,
               value = sprintf("the map's value in the cell that month, %s; 0 where the map is zero", u)),
    samples = c(date, cells = sprintf("the sample's count, %s", u), lon = "the sample's longitude in decimal degrees east (west is negative)",
                lat = "the sample's latitude in decimal degrees north", cell = "the grid cell the sample falls in; NA just outside the grid",
                cell_type = paste0("water = the sample's cell is a water cell of the grid and has map values; coastal = the grid treats the cell as land (shoreline, bay and estuary stations): ",
                                   "no map value there, but the model uses the sample like any other; outside = just off the grid",
                                   if (any(sample_cell_type(product, product$samples$cell) == "no_data")) "; no_data = a water cell of the grid without map values" else "")),
    grid = c(cell = "the number of the grid cell, counted row by row from the northwest corner", row = "its row, 1 at the north edge", col = "its column, 1 at the west edge",
             center, km2 = "the cell's area in km2", depth_m = "its depth in meters", nearshore = "TRUE when the cell is in the nearshore set of the pipeline")[names(grid_table(product, list(cells = integer(0))))],
    region = c(cell = "the number of the grid cell, counted row by row from the northwest corner", row = "its row, 1 at the north edge", col = "its column, 1 at the west edge", center,
               cell_type = paste0("water = a water cell of the grid with map values, a row of the grid table; land = a cell the grid treats as land: no map value, and a sample taken in it is a coastal station",
                                  if (any(product$cells$water & !product$cells$domain)) "; no_data = a water cell of the grid without map values" else "")),
    stop("Unknown table: ", table, call. = FALSE))
}

#' A short description of each file of a download, by table ("monthly", "values", "samples", "grid",
#' and "region", the region file of a drawn region) and by grid format ("ascii", "netcdf"), for the
#' list of the files in the README: the file's name
#' in words, what it is, then what it carries. The wording follows what the product carries (the
#' classes, the samples and their source, the columns on how a map was made, the optional columns of
#' grid.csv), as data_columns() does.
#' @param zeros as in export_spec_data(): FALSE when the cell values hold the values above zero only.
#' @return a named character vector; no "samples" for a product without samples.
data_descriptions <- function(product, zeros = TRUE) {
  u <- product$units
  cap <- function(s) paste0(toupper(substr(s, 1, 1)), substring(s, 2))
  join <- function(x) if (length(x) > 1) paste0(paste(x[-length(x)], collapse = ", "), " and ", x[length(x)]) else x
  monthly <- c(sprintf("each month's %s (the sum of the cell values), mean and maximum", product$total_column),
               if (!is.null(product$style$bands)) "the cells above zero by class, and the cells and their area at or above each threshold" else "the cells above zero",
               if (!is.null(product$samples)) "the samples taken there",
               if (any(DATA_METHOD_COLUMNS %in% names(product$summary))) "how the map was made")
  center <- "the cell's number and the longitude and latitude of its center"
  extra <- c(km2 = "its area", depth_m = "its depth", nearshore = "the nearshore flag")
  out <- c(monthly = sprintf("The monthly table: the time series of the region. %s.", cap(paste(monthly, collapse = "; "))),
           values = if (!isFALSE(zeros)) sprintf("The cell values: the maps as a table. The value of each grid cell of the region in each month, in %s, with %s.", u, center)
                    else sprintf("The cell values: the maps as a table, the values above zero only. Each value, in %s, with %s; a cell of the region that a month does not list is at zero in that month.", u, center),
           samples = sprintf("The samples: observations, not map values. Each sample taken in the region in these months%s, with its count in %s, its own longitude and latitude, and the grid cell it falls in with that cell's type (water, coastal or outside).",
                             if (!is.null(product$credit$samples)) sprintf(" (%s)", product$credit$samples) else "", u),
           grid = sprintf("The grid cells: the region as resolved. Each grid cell of the region that carries data: %s. The other tables name a cell by this number.",
                          join(c("its number", "row and column", "the longitude and latitude of its center", unname(extra[intersect(names(extra), names(product$cells))])))),
           region = sprintf(paste("The region's cells: a drawn region as given. Each cell outlined or shaded, with its number, row and column, its center and its type (%s).",
                                  "A land cell has no map value; a land cell on the coast includes the samples taken there. The same file names the region to the command line."),
                            if (any(product$cells$water & !product$cells$domain)) "water, land or no_data" else "water or land"),
           ascii = sprintf("The ESRI ASCII grids: the maps for a GIS. The map of each month on the region's window of whole cells, in %s, with NODATA where the region has no data.", u),
           netcdf = sprintf("The NetCDF file: the maps on time, latitude and longitude. The variable %s in %s, missing where the region has no data, with the cell numbers, the cell areas and the months beside it.",
                            netcdf_name(product), u))
  if (is.null(product$samples)) out[names(out) != "samples"] else out
}
