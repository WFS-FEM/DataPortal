# The data downloads (issue #3): the tables behind the maps and the maps themselves as files, for a
# range of months and a region. One download is one zip: the tables asked for (the monthly table,
# the cell values, the samples), the maps as grids where asked for (ESRI ASCII grids, one per month,
# and one NetCDF file; R/data_grids.R), the table of the region's grid cells, and a README.txt that
# states the region, describes each file, defines every column and prints the provenance and the
# attribution.
# The pair follows the figure exports (R/export.R): export_spec_data() turns a request into a
# validated specification (which tables, which months, which region, the names, a line that says
# what the download holds or why it cannot be made); export_run_data() writes it. Between the
# writing and the zip stands the check: export_verify_data() reads every file back from disk and
# tests it against the region and the product; a failed check delivers nothing, and the README
# prints what was checked.
# Nothing here reads or writes the pre-render cache or opens a graphics device.

DATA_ITEMS <- c(monthly = "the monthly table", values = "the cell values", samples = "the samples",   # what a download may hold, in the order of the page:
                ascii = "the ESRI ASCII grids", netcdf = "the NetCDF file")                              # three tables, then the maps as grids
DATA_TABLES <- c("monthly", "values", "samples")   # the items that are tables (CSV files); the others are grids
DATA_MAX_ROWS <- 3e6        # the rows of the cell values of one download unless the preset says otherwise (the whole record of the red tide maps is 1.9 million)
EXCEL_MAX_ROWS <- 1048576   # the rows a spreadsheet opens: said with the request, never a limit

#' A count with its noun: "1 row", "40 rows", "1,898,564 rows".
count_of <- function(n, noun) sprintf("%s %s%s", fmt_n(n), noun, if (n == 1) "" else "s")

#' A list in words: "a", "a and b", "a, b and c".
join_and <- function(x) if (length(x) > 1) paste0(paste(x[-length(x)], collapse = ", "), " and ", x[length(x)]) else x

#' The limit of one data download: the rows of its cell values (DATA_MAX_ROWS), or what the preset
#' gives in site$export$max_rows, beside the months of the figure exports (export_limits()).
export_limits_data <- function(site = NULL) {
  v <- suppressWarnings(as.numeric(site$export$max_rows))
  list(max_rows = if (length(v) == 1 && !is.na(v) && v > 0) v else DATA_MAX_ROWS)
}

#' The specification of a data download, validated against the product and the limit. Nothing is
#' written. A request that cannot be made comes back with ok = FALSE and the reason in `message`.
#' @param from,to the first and the last month (yrmo); one month when they are equal.
#' @param region  a region (R/region.R), one already resolved (region_resolve()), or what as_region() takes.
#' @param items   what is asked for, among names(DATA_ITEMS): the tables and the grids; the table of the grid cells is always added.
#' @param zeros   list every data cell in the cell values (the default); FALSE: the values above zero only.
#' @param limits  export_limits_data(site).
#' @param netcdf  can this R write the NetCDF file (netcdf_available(): the ncdf4 package, asked without loading it)?
#' @return list(ok, message, what = "data", items, zeros, months, n, region, rows, files, grids, name,
#'   zip, n_steps, notes, label): the months and their count, the resolved region, the rows of each
#'   table, the names of the tables (by table; `grid` the table of the cells), of the grids (`ascii`
#'   one per month under ascii/, `prj` their projection files, `netcdf`) and of the download, the
#'   steps the progress counts, sentences on the size of the files, and a line that says what the
#'   download holds.
export_spec_data <- function(product, from, to = from, region = region_domain(), items = "monthly", zeros = TRUE, limits = export_limits_data(), netcdf = netcdf_available()) {
  bad <- function(...) list(ok = FALSE, message = sprintf(...), what = "data")
  items <- unique(as.character(unlist(items)))
  if (!length(items)) return(bad("Nothing to export: choose a table or a grid"))
  unknown <- setdiff(items, names(DATA_ITEMS))
  if (length(unknown)) return(bad("Unknown item: %s (available: %s)", paste(unknown, collapse = ", "), paste(names(DATA_ITEMS), collapse = ", ")))
  items <- names(DATA_ITEMS)[names(DATA_ITEMS) %in% items]
  if ("samples" %in% items && is.null(product$samples)) return(bad("%s carries no samples", product$name))
  if ("ascii" %in% items && !is.null(ascii_refusal(product))) return(bad("%s", ascii_refusal(product)))
  if ("netcdf" %in% items && !isTRUE(netcdf)) return(bad("The NetCDF file needs the ncdf4 package, which is not installed here: install.packages(\"ncdf4\")"))
  r <- export_months(product, from, to)
  if (!is.null(r$message)) return(bad("%s", r$message))
  months <- r$months; n <- length(months)
  rr <- if (inherits(region, "region_resolved")) region else region_resolve(region, product)
  if (!isTRUE(rr$ok)) return(bad("%s", rr$message))
  zeros <- !isFALSE(zeros)
  rows <- list()
  if ("monthly" %in% items) rows$monthly <- n
  if ("values" %in% items) rows$values <- if (zeros) rr$n_cells * n else sum(product$values[rr$cells, months] > 0)
  if ("samples" %in% items) rows$samples <- length(region_samples(rr, product, months))
  rows$grid <- rr$n_cells
  free <- identical(rr$region$type, "cells")   # a drawn region: its list of cells travels with the download
  if (free) rows$region <- length(rr$inside)
  size <- if (zeros) sprintf(" (%s x %s)", count_of(rr$n_cells, "cell"), count_of(n, "month")) else " (the values above zero)"
  if (!is.null(rows$values) && rows$values > limits$max_rows)
    return(bad("The cell values would hold %s%s; a download holds at most %s: ask for fewer months%s", count_of(rows$values, "row"), size, fmt_n(limits$max_rows),
               if (zeros) ", a smaller region, or the values above zero only" else " or a smaller region"))
  span <- if (n > 1) sprintf("%s-%s", months[1], months[n]) else months
  tag <- region_tag(rr$region); mark <- if (nzchar(tag)) paste0("_", tag) else ""
  files <- list()
  if ("monthly" %in% items) files$monthly <- sprintf("%s_monthly_%s%s.csv", product$id, span, mark)
  if ("values" %in% items) files$values <- sprintf("%s_values_%s%s%s.csv", product$id, span, mark, if (zeros) "" else "_positive")
  if ("samples" %in% items) files$samples <- sprintf("%s_samples_%s%s.csv", product$id, span, mark)
  files$grid <- sprintf("%s_grid%s.csv", product$id, mark)
  if (free) files$region <- sprintf("%s_region%s.csv", product$id, mark)
  grids <- list()
  if ("ascii" %in% items) {
    grids$ascii <- sprintf("ascii/%s_values_%s%s.asc", product$id, months, mark)
    if (grid_is_wgs84(product)) grids$prj <- sub("[.]asc$", ".prj", grids$ascii)
  }
  if ("netcdf" %in% items) grids$netcdf <- sprintf("%s_values_%s%s.nc", product$id, span, mark)
  holds <- c(count_of(length(files), "CSV file"), if ("ascii" %in% items) count_of(n, "ESRI ASCII grid"), if ("netcdf" %in% items) "1 NetCDF file")
  what <- c(unname(DATA_ITEMS[intersect(items, DATA_TABLES)]), "the grid cells", if (free) "the region's cells", if (length(grids)) "the maps")
  when <- if (n > 1) sprintf("%s to %s", month_short(months[1]), month_short(months[n])) else month_name(months)
  label <- sprintf("%s in one zip: %s of %s, %s in %s", join_and(holds), join_and(what), when, count_of(rr$n_cells, "grid cell"), region_label(rr))
  notes <- rr$notes
  if (!is.null(rows$values)) notes <- c(notes, sprintf("The cell values hold %s%s%s.", count_of(rows$values, "row"), size,
                                                        if (rows$values > EXCEL_MAX_ROWS) sprintf(", more than a spreadsheet opens (%s)", fmt_n(EXCEL_MAX_ROWS)) else ""))
  if (!is.null(rows$samples)) notes <- c(notes, sprintf("The samples table holds %s.", count_of(rows$samples, "row")))
  if (length(grids)) notes <- c(notes, sprintf("The grids hold %s by %s, the region's window.", count_of(rr$window$ncols, "column"), count_of(rr$window$nrows, "row")))
  list(ok = TRUE, message = "", what = "data", items = items, zeros = zeros, months = months, n = n, region = rr, rows = rows, files = files, grids = grids,
       name = sprintf("%s_data_%s%s.zip", product$id, span, mark), zip = TRUE,
       n_steps = 1 + free + ("monthly" %in% items) + (if ("values" %in% items) n else 0) + ("samples" %in% items) +   # the tables (the cell values month by month; the region file of a drawn region),
                 (if ("ascii" %in% items) n else 0) + ("netcdf" %in% items) + 2,                               # the grids (the ASCII grids month by month), the check, the zip
       notes = notes, label = label)
}

#' Are two numeric vectors the same within a relative tolerance, and missing in the same places? The
#' check of a download compares what it reads back with the product through it: on this machine the
#' numbers read back exactly, and a tolerance of 1e-12 keeps the check sound on a host whose reading
#' of 17 digits may differ in the last place.
same_numbers <- function(a, b, tol = 1e-12) {
  length(a) == length(b) && identical(is.na(a), is.na(b)) && all(abs(a - b) <= tol * pmax(abs(a), abs(b)), na.rm = TRUE)
}

#' The check of a data download before it is delivered: every file read back from disk and tested
#' against the region and the product.
#' @param dir  the folder the files were written into.
#' @param spec the export_spec_data() they were written from.
#' @return list(ok, message, lines): the first failure as "<file>: <what>", or the sentences that
#'   say what was checked, for the README.
export_verify_data <- function(dir, product, spec) {
  rr <- spec$region; C <- product$cells; V <- product$values; months <- spec$months; nm <- length(months)
  fail <- function(item, ...) list(ok = FALSE, message = sprintf("%s: %s", spec$files[[item]], sprintf(...)), lines = character(0))
  # the table of the cells: the region as resolved
  g <- read_table_csv(file.path(dir, spec$files$grid))
  if (!identical(as.integer(g$cell), as.integer(rr$cells))) return(fail("grid", "its cells are not the region's"))
  if (!all(C$domain[g$cell])) return(fail("grid", "a cell without data"))
  if (!same_numbers(g$lon, C$lon[g$cell]) || !same_numbers(g$lat, C$lat[g$cell])) return(fail("grid", "a center is not its cell's"))
  if (!all(cell_at(C$lon[g$cell], C$lat[g$cell], product$grid) == g$cell)) return(fail("grid", "a center lies outside its cell"))
  if (!all(region_holds(rr, C$lon[g$cell], C$lat[g$cell], g$cell))) return(fail("grid", "a cell outside the region"))
  lines <- sprintf("The table of the grid cells holds the region's %s with data; each center lies in its own cell and in the region.", count_of(rr$n_cells, "cell"))
  # the region file of a drawn region: the cells as given, each with its center and its type
  if (!is.null(spec$files$region)) {
    q <- read_table_csv(file.path(dir, spec$files$region))
    if (!identical(as.integer(q$cell), as.integer(rr$inside))) return(fail("region", "its cells are not the region's"))
    if (!same_numbers(q$lon, C$lon[q$cell]) || !same_numbers(q$lat, C$lat[q$cell]) || !identical(as.integer(q$row), as.integer(C$row[q$cell])) || !identical(as.integer(q$col), as.integer(C$col[q$cell])))
      return(fail("region", "a cell is not at its place on the grid"))
    if (!identical(as.character(q$cell_type), grid_cell_type(product, q$cell))) return(fail("region", "a type is not its cell's"))
    if (!identical(as.integer(q$cell[q$cell_type == "water"]), as.integer(g$cell))) return(fail("region", "its water cells are not the grid table's"))
    lines <- c(lines, sprintf("The region's file lists its %s, each with its center and its type; those of type water are the cells of the grid table.", count_of(length(rr$inside), "cell")))
  }
  # the cell values: every row on a cell of the region, with its center and the product's value
  from_values <- NULL
  if (!is.null(spec$files$values)) {
    x <- scan(file.path(dir, spec$files$values), what = list(year_month = "", year = 0L, month = "", cell = 0L, lon = 0, lat = 0, value = 0), sep = ",", skip = 1, quiet = TRUE)
    ym <- paste0(substr(x$year_month, 1, 4), substr(x$year_month, 6, 7)); mi <- match(ym, months)
    if (length(x$cell) != spec$rows$values) return(fail("values", "%s rows, not %s", fmt_n(length(x$cell)), fmt_n(spec$rows$values)))
    if (anyNA(mi)) return(fail("values", "a month outside the request"))
    if (!all(x$year == as.integer(substr(ym, 1, 4))) || !all(x$month == substr(ym, 5, 6))) return(fail("values", "a date column disagrees with year_month"))
    if (!all(x$cell %in% rr$cells)) return(fail("values", "a cell outside the region"))
    if (!same_numbers(x$lon, C$lon[x$cell]) || !same_numbers(x$lat, C$lat[x$cell])) return(fail("values", "a center is not its cell's"))
    if (anyDuplicated(mi * (nrow(C) + 1) + x$cell)) return(fail("values", "a cell repeats in a month"))
    if (!same_numbers(x$value, V[cbind(x$cell, match(ym, colnames(V)))])) return(fail("values", "a value is not the product's"))
    if (spec$zeros) { if (!all(tabulate(mi, nbins = nm) == rr$n_cells)) return(fail("values", "a month does not hold every cell of the region")) }
    else if (!all(x$value > 0)) return(fail("values", "a value at zero"))
    from_values <- vapply(seq_len(nm), function(i) sum(x$value[mi == i]), 0)
    lines <- c(lines, if (spec$zeros) sprintf("The cell values hold %s: every cell of the region in %s, each row with its cell's center and the product's value.", count_of(length(x$cell), "row"),
                                              if (nm > 1) sprintf("each of the %s months", fmt_n(nm)) else "the month")
                      else sprintf("The cell values hold %s, the values above zero: each on a cell of the region, with its cell's center and the product's value.", count_of(length(x$cell), "row")))
  }
  # the monthly table: recomputed by a second path, month by month
  if (!is.null(spec$files$monthly)) {
    t <- read_table_csv(file.path(dir, spec$files$monthly)); tc <- product$total_column
    if (nrow(t) != nm || !identical(t$year_month, month_label(months))) return(fail("monthly", "its months are not the request's"))
    total <- vapply(months, function(m) sum(V[rr$cells, m]), 0)
    if (!same_numbers(t[[tc]], unname(total), tol = 1e-9)) return(fail("monthly", "%s is not the sum over the region's cells", tc))
    if (!all(t$n_cells == rr$n_cells)) return(fail("monthly", "n_cells is not the region's"))
    if (!all(t$n_pos == vapply(months, function(m) sum(V[rr$cells, m] > 0), 0))) return(fail("monthly", "n_pos is not the count of the region's cells above zero"))
    if (!is.null(from_values) && !same_numbers(t[[tc]], from_values, tol = 1e-9)) return(fail("monthly", "%s is not the sum of the cell values written", tc))
    said <- sprintf("The monthly table: %s and the cells above zero, recomputed month by month from the product, agree", tc)
    if (!is.null(from_values)) said <- paste0(said, "; the cell values written sum to it")
    if (identical(rr$region$type, "domain")) {
      shared <- setdiff(intersect(names(t), names(product$summary)), c("year", "month"))
      S <- product$summary[match(months, product$summary$yrmo), , drop = FALSE]
      for (k in shared) {
        same <- if (is.numeric(t[[k]]) && is.numeric(S[[k]])) same_numbers(as.numeric(t[[k]]), as.numeric(S[[k]]), tol = 1e-9) else identical(as.character(t[[k]]), as.character(S[[k]]))
        if (!same) return(fail("monthly", "%s is not the bundle's", k))
      }
      said <- paste0(said, sprintf("; for the whole domain its %s shared columns equal the bundle's summary", length(shared)))
    }
    lines <- c(lines, paste0(said, "."))
  }
  # the samples: the bundle's rows of the region
  if (!is.null(spec$files$samples)) {
    s <- read_table_csv(file.path(dir, spec$files$samples))
    src <- product$samples[region_samples(rr, product, months), , drop = FALSE]
    if (nrow(s) != nrow(src)) return(fail("samples", "%s rows, not %s", fmt_n(nrow(s)), fmt_n(nrow(src))))
    if (!identical(as.character(s$year_month), date_columns(src$yrmo)$year_month)) return(fail("samples", "its months are not the bundle's"))
    if (!same_numbers(as.numeric(s$cells), src$cells) || !same_numbers(as.numeric(s$lon), src$lon) || !same_numbers(as.numeric(s$lat), src$lat) ||
        !identical(as.integer(s$cell), as.integer(src$cell)) || !identical(as.character(s$cell_type), sample_cell_type(product, src$cell))) return(fail("samples", "a row is not the bundle's"))
    if (!all(region_holds(rr, src$lon, src$lat, src$cell))) return(fail("samples", "a sample outside the region"))
    lines <- c(lines, sprintf("The samples table holds %s: the bundle's samples of the region in these months, each in the region by %s.", count_of(nrow(s), "row"),
                              if (identical(rr$region$type, "cells")) "the grid cell it falls in" else "its own coordinates"))   # the rule of the region (region_holds())
  }
  # the grids: each file read back and placed on the region's window, cell for cell (R/data_grids.R)
  fail_at <- function(name, what) list(ok = FALSE, message = sprintf("%s: %s", name, what), lines = character(0))
  w <- rr$window
  if (!is.null(spec$grids$ascii)) {
    for (i in seq_len(nm)) {
      wrong <- check_ascii_grid(file.path(dir, spec$grids$ascii[i]), product, rr, months[i])
      if (!is.null(wrong)) return(fail_at(spec$grids$ascii[i], wrong))
    }
    for (f in spec$grids$prj) if (!file.exists(file.path(dir, f)) || !identical(readLines(file.path(dir, f), warn = FALSE), WGS84_PRJ)) return(fail_at(f, "it is not the projection file of WGS 84"))
    lines <- c(lines, sprintf("%s on the region's window, %s by %s, cell for cell; %s the cells with a value are the region's %s, with the product's values, and every other cell is NODATA.",
                              if (nm > 1) sprintf("The %s ESRI ASCII grids: each header places its grid", fmt_n(nm)) else "The ESRI ASCII grid: its header places the grid",
                              count_of(w$ncols, "column"), count_of(w$nrows, "row"), if (nm > 1) "in each" else "in it", fmt_n(rr$n_cells)))
  }
  if (!is.null(spec$grids$netcdf)) {
    wrong <- check_netcdf_grid(file.path(dir, spec$grids$netcdf), product, rr, months)
    if (!is.null(wrong)) return(fail_at(spec$grids$netcdf, wrong))
    lines <- c(lines, sprintf("The NetCDF file, read back through ncdf4: %s on %s by %s; its coordinates are the bundle's cell centers, each in its own cell; %s the cells with a value are the region's %s, with the product's values, and every other cell is missing.",
                              count_of(nm, "month"), count_of(w$nrows, "latitude"), count_of(w$ncols, "longitude"), if (nm > 1) "in every month" else "in the month", fmt_n(rr$n_cells)))
  }
  list(ok = TRUE, message = "", lines = lines)
}

#' What a user of a download should know before using the numbers, one sentence or two per item, for
#' the README. The items follow what the product carries (the columns on how a map was made, samples)
#' and what the download holds (`grids`: the maps as ESRI ASCII grids or as a NetCDF file).
data_cautions <- function(product, grids = FALSE) {
  tc <- product$total_column
  c("The maps are model products, not observations: the Attribution below names the method and its sources.",
    if (any(c("use", "fit_status") %in% names(product$summary))) "How a month's map was made differs from month to month (the columns use, fit_status and viirs_status of the monthly table), so months are not strictly comparable; a month without a fitted model is a map of zeros.",
    if (!is.null(product$samples)) "A zero is a cell the map leaves at zero that month. It is not a place sampled and found clean: the samples table holds what was sampled.",
    sprintf("The column %s is a sum over the region's cells and grows with the region: compare regions by mean or by the area columns.", tc),
    if (grids) "Land and the water cells without data are in no table and are missing in the grids." else "Land and the water cells without data are in no table.",
    if (grids) "The grids are files for a GIS and for analysis, on the region's window only. They are not Ecospace driver files: those remain the pipeline's own, on the full grid.",
    if (!is.null(product$samples)) "The samples are kept as the bundle delivers them, repeated rows and coastal stations included. A coastal station (cell_type coastal) lies in a cell the grid treats as land, so the maps have no value in its own cell.",
    "The numbers are printed so that they read back exactly (15 significant digits, 17 where needed); the digits do not express precision.",
    sprintf("In a spreadsheet, a year_month such as 2018-09 opens as a date (the year and month columns are there for that), and a table of more than %s rows does not open whole.", fmt_n(EXCEL_MAX_ROWS)),
    "The data change with each monthly run of the pipeline: cite the data line under Provenance.")
}

#' A region as resolved, in one sentence: its cells with data, their area, and its window of whole cells.
region_resolved_line <- function(rr) {
  w <- rr$window
  sprintf("As resolved: %s with data, %s km2, within the rectangle of whole cells from longitude %s to %s and latitude %s to %s (%s by %s of the grid).",
          count_of(rr$n_cells, "grid cell"), fmt_n(round(rr$km2)), fmt_num(w$extent[1]), fmt_num(w$extent[2]), fmt_num(w$extent[3]), fmt_num(w$extent[4]),
          count_of(w$ncols, "column"), count_of(w$nrows, "row"))
}

#' How the grids of a download are laid out, one paragraph per format in the download, for the
#' README: the header and the order of an ESRI ASCII grid, the variables of the NetCDF file.
grid_notes <- function(product, spec) {
  w <- spec$region$window; u <- product$units
  where <- "on land, on water without data and on the cells of the window outside the region"
  c(if (!is.null(spec$grids$ascii))
      sprintf(paste("ESRI ASCII: one text file per month under ascii/. The header gives NCOLS and NROWS (%s by %s), XLLCORNER and YLLCORNER (the southwest corner of the region's window, %s and %s),",
                    "CELLSIZE (%s degrees, printed so that it reads back exactly) and NODATA_value (%s). The values follow row by row from north to south, each row from west to east, in %s.",
                    "The grid has NODATA %s.%s GIS software reads such a grid as 32-bit floats, about seven significant digits; the portal's cell values and NetCDF file carry the numbers in full."),
              w$ncols, w$nrows, fmt_num(w$extent[1]), fmt_num(w$extent[3]), fmt_num(grid_cell_size(product)[["dx"]]), ASCII_NODATA, u, where,
              if (!is.null(spec$grids$prj)) " The .prj beside each grid names WGS 84 longitude and latitude (EPSG:4326)." else ""),
    if (!is.null(spec$grids$netcdf))
      sprintf(paste("NetCDF: one file, NetCDF-4 with compression, CF-1.8 conventions. The variable %s(time, lat, lon) holds the maps in %s as doubles and is missing (NaN, its _FillValue) %s.",
                    "lon and lat are the centers of the cells in decimal degrees%s, latitude from south to north. time is the first day of each month in days since 1970-01-01, and yrmo(time) is the month as YYYYMM.",
                    "cell(lat, lon) is the number of the grid cell, as in the tables, and km2(lat, lon) its area. The global attributes carry the title, the provenance, the region and what to know before using the data."),
              netcdf_name(product), u, where, if (grid_is_wgs84(product)) " (WGS 84, named by the variable crs)" else ""))
}

#' What to know before using the maps, for the comment attribute of the NetCDF file, which may travel
#' without its README: the sentences of data_cautions() that concern the maps.
netcdf_comment <- function(product) {
  c("The maps are model products, not observations.",
    if (any(c("use", "fit_status") %in% names(product$summary))) "How a month's map was made differs from month to month, so months are not strictly comparable; a month without a fitted model is a map of zeros.",
    if (!is.null(product$samples)) "A zero is a cell the map leaves at zero that month, not a place sampled and found clean.",
    "The values are missing on land, on water without data and on the cells outside the region.",
    "The data change with each monthly run of the pipeline: cite the source attribute.",
    "The README.txt of the download defines the files, prints the checks made before delivery and gives the attribution.")
}

#' The global attributes of the NetCDF file of a download, after Conventions: the title, who made the
#' maps, the data line and the funding (the three lines of the footer of an exported figure, where
#' the product has a credit), the bundle, the region as given and as resolved, and the cautions. No
#' date of export: the same request writes the same file.
netcdf_attributes <- function(product, spec) {
  rr <- spec$region; n <- spec$n; cr <- product$credit
  when <- if (n > 1) sprintf("%s to %s", month_name(spec$months[1]), month_name(spec$months[n])) else month_name(spec$months)
  c(list(title = sprintf("%s: the maps of %s, %s", product$name, when, region_label(rr))),
    if (!is.null(cr$by)) list(creator_name = cr$by),
    list(source = provenance_line(product)),
    if (!is.null(cr$funding)) list(acknowledgement = cr$funding),
    list(bundle = bundle_line(product), region = c(region_given(rr), region_resolved_line(rr)), comment = netcdf_comment(product)))
}

#' The README.txt of a data download: what it holds, the region as given and as resolved, the months,
#' the files with their rows and a short description of each (data_descriptions()), a definition of
#' every column, the layout of the grids, the checks, what to know before using the data, the
#' provenance (the footer of the figures and the bundle with its schema) and the attribution (the
#' text of ATTRIBUTION.md). It names the source of the data, as the figure exports do.
#' @param receipt the result of the check (export_verify_data()): its sentences are printed.
#' @param root    the portal root (ATTRIBUTION.md).
export_readme_data <- function(product, spec, receipt, root = ".", date = Sys.Date()) {
  rr <- spec$region; g <- product$grid; w <- rr$window; n <- spec$n
  wrap <- function(x, indent = 0, exdent = indent + 2) unlist(lapply(x, strwrap, width = 100, indent = indent, exdent = exdent))
  region <- c(region_given(rr), region_resolved_line(rr),
              sprintf("Not in the tables: %s and %s without data%s.", count_of(rr$n_land, "land cell"), count_of(rr$n_nodata, "water cell"), if (!is.null(g$atlantic_box)) " (the Atlantic-side box)" else ""),
              rr$notes)
  if (!is.null(spec$rows$samples)) {
    s <- product$samples[region_samples(rr, product, spec$months), , drop = FALSE]
    type <- sample_cell_type(product, s$cell); n_of <- function(k) fmt_n(sum(type == k))
    region <- c(region, sprintf("Samples: %s in these months; %s on a water cell with map values, %s at coastal stations (cells the grid treats as land), %s just outside the grid%s.",
                                fmt_n(nrow(s)), n_of("water"), n_of("coastal"), n_of("outside"), if (any(type == "no_data")) sprintf(", %s on a water cell without map values", n_of("no_data")) else ""))
    near <- region_near_samples(rr, product, spec$months)   # a box: the samples a rounding step outside an edge
    if (near > 0) region <- c(region, sprintf("Not among them: %s stored a rounding step outside an edge of the box (within 0.0000005 degrees of it); a sample belongs to the box by its position as the bundle stores it.",
                                              count_of(near, "sample")))
  }
  what <- c(monthly = "one row per month", values = if (spec$zeros) "a row for every cell of the region in every month" else "a row for every value above zero",
            samples = "a row per sample", grid = if (is.null(spec$files$region)) "a row per grid cell of the region" else "a row per grid cell of the region with data",
            region = "a row per grid cell of the region as given")
  about <- data_descriptions(product, zeros = spec$zeros)
  files <- unlist(lapply(names(spec$files), function(k) c(wrap(sprintf("%s: %s, %s", spec$files[[k]], what[[k]], count_of(spec$rows[[k]], "row")), indent = 2), wrap(about[[k]], indent = 4, exdent = 4))))   # the file with its rows, then its description as a block
  if (!is.null(spec$grids$ascii))    # the grids: the ASCII grids by their pattern, one line for all the months
    files <- c(files, wrap(sprintf("%s: one grid per month, %s%s", sub(spec$months[1], "<yyyymm>", spec$grids$ascii[1], fixed = TRUE), count_of(n, "file"),
                                   if (!is.null(spec$grids$prj)) ", each with a .prj" else ""), indent = 2), wrap(about[["ascii"]], indent = 4, exdent = 4))
  if (!is.null(spec$grids$netcdf))
    files <- c(files, wrap(sprintf("%s: one file, %s on %s by %s", spec$grids$netcdf, count_of(n, "month"), count_of(w$nrows, "latitude"), count_of(w$ncols, "longitude")), indent = 2),
               wrap(about[["netcdf"]], indent = 4, exdent = 4))
  columns <- unlist(lapply(names(spec$files), function(k) { d <- data_columns(product, k); c(paste0("  ", spec$files[[k]]), wrap(sprintf("%s: %s", names(d), d), indent = 4)) }))
  c(sprintf("%s: exported data", product$name), "",
    wrap(spec$label),
    sprintf("Exported %s.", format(date, "%Y-%m-%d")), "",
    "Region", wrap(region), "",
    "Months", if (n > 1) sprintf("%s to %s, %s months.", month_name(spec$months[1]), month_name(spec$months[n]), fmt_n(n)) else sprintf("%s.", month_name(spec$months)), "",
    "Files", files, "",
    "Columns", columns, "",
    if (length(spec$grids)) c("Grids", wrap(grid_notes(product, spec)), ""),
    "Checks", "Before the download was delivered, each file was read back and tested:", wrap(receipt$lines), "",
    "Before you use the data", wrap(data_cautions(product, grids = length(spec$grids) > 0)), "",
    "Provenance", wrap(export_footer(product)), bundle_line(product), "",
    "Attribution", unlist(lapply(attribution_text(root, reports = FALSE, urls = TRUE), function(p) c(strwrap(p, width = 100), ""))))
}

#' Write a data download to `file`: one zip of the tables and the grids asked for, the table of the
#' region's grid cells and README.txt. The files are written into a temporary folder, read back and
#' checked (export_verify_data()), and zipped only when the check passes; the folder is removed
#' afterwards. The ASCII grids lie in the folder ascii/ of the zip, each with its projection file.
#' @param spec     an export_spec_data() with ok = TRUE.
#' @param file     the file to write (the download handler's path, or the script's).
#' @param root     the portal root (ATTRIBUTION.md).
#' @param progress a function(i, n) called after each step (a table, each month of the cell values
#'   and of the ASCII grids, the NetCDF file, the check, the zip), or NULL.
#' @param check    the check before delivery; an argument so that the tests can make it fail.
export_run_data <- function(product, spec, file, root = ".", progress = NULL, check = export_verify_data) {
  if (!isTRUE(spec$ok)) stop("The export cannot be made: ", spec$message, call. = FALSE)
  if (!requireNamespace("zip", quietly = TRUE)) stop("A data download needs the zip package: install.packages(\"zip\")", call. = FALSE)
  attribution_text(root)   # read before anything is written: a missing ATTRIBUTION.md stops here
  dir <- tempfile("export_data_"); dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  rr <- spec$region; done <- 0
  tick <- function() { done <<- done + 1; if (is.function(progress)) progress(done, spec$n_steps) }
  path <- function(item) file.path(dir, spec$files[[item]])
  if ("monthly" %in% spec$items) { write_table_csv(monthly_table(product, rr, spec$months), path("monthly")); tick() }
  if ("values" %in% spec$items) write_values_csv(path("values"), product, rr, spec$months, zeros = spec$zeros, progress = function(i, n) tick())
  if ("samples" %in% spec$items) { write_table_csv(samples_table(product, rr, spec$months), path("samples")); tick() }
  write_table_csv(grid_table(product, rr), path("grid")); tick()
  if (!is.null(spec$files$region)) { write_table_csv(region_table(product, rr), path("region")); tick() }
  if ("ascii" %in% spec$items) {
    dir.create(file.path(dir, "ascii"))
    for (i in seq_along(spec$months)) { f <- file.path(dir, spec$grids$ascii[i]); write_ascii_grid(f, product, rr, spec$months[i]); write_ascii_prj(f, product); tick() }
  }
  if ("netcdf" %in% spec$items) { write_netcdf_grid(file.path(dir, spec$grids$netcdf), product, rr, spec$months, attributes = netcdf_attributes(product, spec)); tick() }
  receipt <- check(dir, product, spec)
  if (!isTRUE(receipt$ok)) stop("The export failed its own check and was not delivered: ", receipt$message, call. = FALSE)
  tick()
  write_lines_lf(export_readme_data(product, spec, receipt, root), file.path(dir, "README.txt"))
  file <- normalizePath(file, winslash = "/", mustWork = FALSE)
  if (file.exists(file)) unlink(file)
  zip::zip(file, files = c(unlist(spec$files, use.names = FALSE), unlist(spec$grids, use.names = FALSE), "README.txt"), root = dir, mode = "mirror")
  tick()
  invisible(file)
}
