# Are the data of a download accurate? (Issue #3: Holden's question at checkpoint E, 25 Nov 2026.)
# The script makes downloads from the command line, as a user would, and then checks their files
# without any of the portal's code: it reads them in base R (the NetCDF file through ncdf4), reads
# the bundle in base R as its SCHEMA.md says (section 8), and reads the pipeline's own ASCII maps
# from the RedTideMaps clone beside this repository, each first checked against the md5 the bundle
# records for it. The downloads: the test box (Tampa Bay to Charlotte Harbor, longitude -83.5 to -82,
# latitude 26.5 to 28) for the whole record with every item, and the monthly tables of four boxes
# that divide the grid between them.
# What is compared:
#   1. the cells of the box, found here by a plain filter of grid.csv, with the download's grid table;
#   2. every cell value of the download with the bundle's, and with the pipeline's ASCII map of the month;
#   3. every ESRI ASCII grid of the download, cell for cell over its window, with the pipeline's ASCII map;
#   4. the NetCDF file with the bundle's values;
#   5. every column of the monthly table, recomputed here from the download's cell values and samples
#      by the definitions of the README (the five columns on how a map was made: the bundle's summary);
#   6. the samples with the bundle's, filtered here by their own longitude and latitude;
#   7. the four boxes summed, month by month, with the pipeline's own summary of the whole domain;
#   8. the samples with the pipeline's own table of filtered FWC samples, the file the bundle names;
#   9. a free region (--region cells:<file>) made of the grid cells of the test box, land cells
#      among them: its region file, its cell values and its monthly table against the box's, and
#      its samples against the bundle's samples whose grid cell is listed.
# It prints, check by check, how many numbers were compared and how many differ, and ends with an
# error if any does. With --tamper one cell value of the download is raised by 1 cell/L after it is
# read, to show that the comparisons notice: the checks of the cell values and of the monthly table
# must then fail.
# Run from the repository root: Rscript docs/issue3_part3-data-portal/data_accuracy_issue3.R [<RedTideMaps folder>] [--tamper]
args <- commandArgs(TRUE)
tamper <- "--tamper" %in% args; args <- setdiff(args, "--tamper")
rtm <- if (length(args)) args[1] else file.path("..", "RedTideMaps")
bundle <- file.path("data", "redtide_5min")
box <- c(west = -83.5, east = -82, south = 26.5, north = 28)
failed <- 0L
say <- function(ok, what, ...) { cat(sprintf("%s %s\n", if (isTRUE(ok)) "ok  " else "FAIL", sprintf(what, ...))); if (!isTRUE(ok)) failed <<- failed + 1L; invisible(ok) }
n <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
differ <- function(a, b, tol = 0) {   # how many of two vectors' entries differ: missing in different places, or apart by more than tol (relative, at least absolute)
  if (length(a) != length(b)) return(max(length(a), length(b)))
  if (is.character(a) || is.character(b) || is.logical(a)) return(sum(is.na(a) != is.na(b) | (!is.na(a) & !is.na(b) & a != b)))
  sum(is.na(a) != is.na(b) | (!is.na(a) & !is.na(b) & abs(a - b) > tol * pmax(1, abs(b))))
}
inbox <- function(lon, lat, b = box) lon >= b[["west"]] & lon <= b[["east"]] & lat >= b[["south"]] & lat <= b[["north"]]

# A download from the command line, unzipped: the folder of its files.
download <- function(name, region, items) {
  out <- file.path(tempdir(), "data_accuracy", name); unlink(out, recursive = TRUE); dir.create(out, recursive = TRUE)
  log <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("scripts/export.R", "redtide", "data", "all", "--region", region, "--items", items, "--out", shQuote(out)), stdout = TRUE, stderr = TRUE))
  z <- list.files(out, pattern = "[.]zip$", full.names = TRUE)
  if (length(z) != 1) stop("The download failed: ", paste(log, collapse = "\n"), call. = FALSE)
  utils::unzip(z, exdir = out)
  cat(sprintf("download: scripts/export.R redtide data all --region %s --items %s -> %s, %s bytes\n", region, items, basename(z), n(file.size(z))))
  out
}
one <- function(dir, pattern) { f <- list.files(dir, pattern = pattern, full.names = TRUE); stopifnot(length(f) == 1); f }
csv <- function(f) utils::read.csv(f, colClasses = c(year_month = "character"), stringsAsFactors = FALSE)

# The bundle in base R (SCHEMA.md, section 8).
meta <- jsonlite::fromJSON(file.path(bundle, "meta.json")); ext <- as.numeric(meta$grid$extent); nc <- meta$grid$ncols; nr <- meta$grid$nrows
grid <- utils::read.csv(file.path(bundle, "grid.csv"))
mon <- utils::read.csv(file.path(bundle, "months.csv"), colClasses = c(yrmo = "character"))
summ <- utils::read.csv(file.path(bundle, "summary", "redtide.csv"), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
vals <- do.call(rbind, lapply(list.files(file.path(bundle, "values", "redtide"), full.names = TRUE), utils::read.csv, colClasses = c("character", "integer", "numeric")))
M <- matrix(0, nrow(grid), nrow(mon), dimnames = list(NULL, mon$yrmo)); M[!grid$domain, ] <- NA
M[cbind(vals$cell, match(vals$yrmo, mon$yrmo))] <- vals$value
samp <- do.call(rbind, lapply(list.files(file.path(bundle, "samples"), full.names = TRUE), utils::read.csv))
samp$yrmo <- sprintf("%04d%02d", samp$year, samp$month)
months <- mon$yrmo[!mon$placeholder]
cat(sprintf("bundle %s at %s: %s cells (%s with data), %s months with a map, %s values above zero, %s samples\n", meta$bundle_id, substr(jsonlite::fromJSON(file.path(bundle, "FETCH.json"))$commit, 1, 7),
            n(nrow(grid)), n(sum(grid$domain)), length(months), n(nrow(vals)), n(nrow(samp))))

# The download of the test box, read in base R.
d <- download("box", sprintf("box:%s", paste(box, collapse = ",")), "monthly,values,samples,ascii,netcdf")
G <- utils::read.csv(one(d, "_grid_")); V <- csv(one(d, "_values_.*[.]csv$")); Tb <- csv(one(d, "_monthly_")); S <- csv(one(d, "_samples_"))
V$yrmo <- sub("-", "", V$year_month, fixed = TRUE); Tb$yrmo <- sub("-", "", Tb$year_month, fixed = TRUE); S$yrmo <- sub("-", "", S$year_month, fixed = TRUE)
if (tamper) { i <- which(V$value > 0)[1]; V$value[i] <- V$value[i] + 1; cat(sprintf("--tamper: the value of cell %s in %s is raised by 1 cell/L after reading\n", V$cell[i], V$year_month[i])) }

cat("\n1. The cells of the box\n")
cells <- grid$cell[grid$domain & inbox(grid$lon, grid$lat)]
say(identical(as.integer(G$cell), cells), "the grid table lists the %s cells with data whose centers lie in the box, found here by a plain filter of grid.csv", n(length(cells)))
k <- c("row", "col", "lon", "lat", "km2", "depth_m", "nearshore")
say(sum(vapply(k, function(x) differ(G[[x]], grid[[x]][cells]), 0)) == 0, "its %s columns beside the cell number equal grid.csv's rows (%s numbers and flags, none differs)", length(k), n(length(k) * length(cells)))

cat("\n2. The cell values\n")
say(nrow(V) == length(cells) * length(months) && !anyDuplicated(V[c("yrmo", "cell")]), "%s rows: each of the %s cells once in each of the %s months", n(nrow(V)), n(length(cells)), length(months))
Vm <- matrix(NA_real_, length(cells), length(months), dimnames = list(NULL, months)); Vm[cbind(match(V$cell, cells), match(V$yrmo, months))] <- V$value
say(differ(as.vector(Vm), as.vector(M[cells, months])) == 0, "every value equals the bundle's, to the last digit (%s values, %s above zero; largest %s cells/L)", n(length(Vm)), n(sum(Vm > 0)), n(round(max(Vm))))
say(differ(V$lon, grid$lon[V$cell]) + differ(V$lat, grid$lat[V$cell]) == 0 && all(V$year == as.integer(substr(V$yrmo, 1, 4))) && all(as.integer(V$month) == as.integer(substr(V$yrmo, 5, 6))),
    "every row carries its cell's center and its month's year and month")
# the pipeline's own ASCII maps: each file first against the md5 the bundle records for it
amd5 <- utils::read.csv(file.path(bundle, "ascii_md5.csv"), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
adir <- file.path(rtm, meta$source$ascii_dir)
md5_lf <- function(f) { b <- readBin(f, "raw", file.size(f)); if (!any(b == as.raw(13L))) return(unname(tools::md5sum(f))); t <- tempfile(); writeBin(b[b != as.raw(13L)], t); on.exit(unlink(t)); unname(tools::md5sum(t)) }
read_asc <- function(f) {   # the header and the values of an ESRI ASCII grid, in the order of the file (row by row from the northwest corner); NODATA as NA
  h <- strsplit(trimws(readLines(f, n = 6, warn = FALSE)), "[[:space:]]+"); hv <- as.numeric(vapply(h, `[`, "", 2)); names(hv) <- tolower(vapply(h, `[`, "", 1))
  v <- scan(f, what = 0, skip = 6, quiet = TRUE); v[v < -1e30] <- NA
  list(h = hv, v = v)
}
A <- matrix(NA_real_, nrow(grid), length(months), dimnames = list(NULL, months)); verified <- character(0)
if (dir.exists(adir)) for (m in months) {
  f <- file.path(adir, amd5$file[match(m, amd5$yrmo)])
  if (!file.exists(f) || !identical(md5_lf(f), amd5$md5[match(m, amd5$yrmo)])) next
  a <- read_asc(f); if (length(a$v) != nrow(grid)) next
  A[, m] <- a$v; verified <- c(verified, m)
}
if (length(verified)) {
  say(length(verified) == length(months), "the pipeline's ASCII maps in %s: %s of %s months are the files the bundle was built from (md5)", adir, length(verified), length(months))
  say(differ(as.vector(Vm[, verified]), as.vector(A[cells, verified])) == 0, "every value equals the number in the pipeline's ASCII map of its month, at its cell (%s values in %s months)", n(length(cells) * length(verified)), length(verified))
} else cat(sprintf("      (no ASCII maps of the pipeline at %s: the comparison with them is left out)\n", adir))

cat("\n3. The ESRI ASCII grids of the download\n")
asc <- list.files(file.path(d, "ascii"), pattern = "[.]asc$", full.names = TRUE); am <- sub("^.*_values_([0-9]{6})_.*$", "\\1", basename(asc))
say(setequal(am, months) && length(list.files(file.path(d, "ascii"), pattern = "[.]prj$")) == length(asc), "%s grids, one per month, each with a .prj", length(asc))
bad_place <- 0L; bad_value <- 0L; bad_pipe <- 0L; compared <- 0L; compared_pipe <- 0L
for (i in seq_along(asc)) {
  a <- read_asc(asc[i]); h <- a$h; m <- am[i]
  c0 <- round((h[["xllcorner"]] - ext[1]) * nc / (ext[2] - ext[1])) + 1; r0 <- round((ext[4] - (h[["yllcorner"]] + h[["nrows"]] * h[["cellsize"]])) * nr / (ext[4] - ext[3])) + 1   # the window's first column and row, from the header alone
  win <- as.vector(t(outer((r0 + seq_len(h[["nrows"]]) - 2) * nc, c0 + seq_len(h[["ncols"]]) - 1, "+")))                                                              # its cells, row by row from its northwest corner
  x <- h[["xllcorner"]] + (rep(seq_len(h[["ncols"]]), h[["nrows"]]) - 0.5) * h[["cellsize"]]; y <- h[["yllcorner"]] + (h[["nrows"]] - rep(seq_len(h[["nrows"]]), each = h[["ncols"]]) + 0.5) * h[["cellsize"]]
  bad_place <- bad_place + sum(abs(x - grid$lon[win]) > 1e-9 | abs(y - grid$lat[win]) > 1e-9)   # the header places each value on its cell's center
  want <- ifelse(win %in% cells, M[win, m], NA)                                                  # the bundle's value on the box's cells, missing on the window's other cells
  bad_value <- bad_value + differ(a$v, want); compared <- compared + length(win)
  if (m %in% verified) { pipe <- ifelse(grid$domain[win], A[win, m], NA); bad_pipe <- bad_pipe + differ(a$v, pipe); compared_pipe <- compared_pipe + length(win) }
}
say(bad_place == 0, "each header places its values on the centers of the grid's cells (%s cells in %s grids, within 1e-9 degrees)", n(compared), length(asc))
say(bad_value == 0, "each grid holds the bundle's value on the box's cells and NODATA on its window's other cells (%s cells compared)", n(compared))
if (length(verified)) say(bad_pipe == 0, "each grid equals the pipeline's ASCII map of its month over its window, value for value and NODATA for NODATA (%s cells in %s months)", n(compared_pipe), length(verified))

cat("\n4. The NetCDF file\n")
if (nzchar(system.file(package = "ncdf4"))) {
  h <- ncdf4::nc_open(one(d, "[.]nc$")); z <- ncdf4::ncvar_get(h, "redtide"); lon <- as.vector(ncdf4::ncvar_get(h, "lon")); lat <- as.vector(ncdf4::ncvar_get(h, "lat")); ym <- as.character(ncdf4::ncvar_get(h, "yrmo")); ncdf4::nc_close(h)
  at <- outer(seq_along(lon), seq_along(lat), function(i, j) match(paste(lon[i], lat[j]), paste(grid$lon, grid$lat)))   # the grid cell of each longitude and latitude of the file, by its center
  say(!anyNA(at) && identical(ym, months), "its %s longitudes and %s latitudes are centers of the grid's cells, and its %s months the months asked for", length(lon), length(lat), length(ym))
  want <- vapply(months, function(m) ifelse(as.vector(at) %in% cells, M[as.vector(at), m], NA), numeric(length(at)))
  say(differ(as.vector(z), as.vector(want)) == 0, "every value equals the bundle's on the box's cells and is missing elsewhere (%s numbers)", n(length(z)))
} else cat("      (ncdf4 is not installed: the NetCDF file is not read)\n")

cat("\n5. The monthly table, recomputed from the download's cell values and samples\n")
km2 <- grid$km2[cells]; band <- function(v) as.vector(table(cut(v[v > 0], c(0, 1e3, 1e4, 1e5, 1e6, Inf), include.lowest = TRUE)))
R <- do.call(rbind, lapply(months, function(m) {
  v <- Vm[, m]; s <- S$cells[S$yrmo == m]; type <- S$cell_type[S$yrmo == m]; top <- if (max(v) > 0) which.max(v) else NA_integer_; b <- band(v); sb <- band(s); u <- summ[match(m, summ$yrmo), ]
  data.frame(year_month = paste(substr(m, 1, 4), substr(m, 5, 6), sep = "-"), year = as.integer(substr(m, 1, 4)), month = as.integer(substr(m, 5, 6)), n_cells = length(cells), km2_cells = sum(km2),
             exposure = sum(v), mean = sum(v) / length(cells), max_cells = max(v), max_cell = cells[top], max_lon = grid$lon[cells[top]], max_lat = grid$lat[cells[top]],
             n_pos = sum(v > 0), n_le1k = b[1], n_1k_10k = b[2], n_10k_100k = b[3], n_100k_1M = b[4], n_gt1M = b[5],
             n_ge10k = sum(v >= 1e4), km2_ge10k = sum(km2[v >= 1e4]), n_ge100k = sum(v >= 1e5), km2_ge100k = sum(km2[v >= 1e5]), n_ge1M = sum(v >= 1e6), km2_ge1M = sum(km2[v >= 1e6]),
             n_samples = length(s), n_samples_water = sum(type == "water"), n_samples_pos = sum(s > 0), s_le1k = sb[1], s_1k_10k = sb[2], s_10k_100k = sb[3], s_100k_1M = sb[4], s_gt1M = sb[5],
             s_max = if (length(s)) max(s) else NA_real_, use = u$use, fit_status = u$fit_status, converged = u$converged, viirs_status = u$viirs_status, hull_flagged = u$hull_flagged, stringsAsFactors = FALSE)
}))
cols <- setdiff(names(Tb), "yrmo")
say(identical(cols, names(R)), "the table has the %s columns of its README, in their order, and %s rows", length(cols), nrow(Tb))
Tb$month <- as.integer(Tb$month)
off <- vapply(cols, function(k) differ(Tb[[k]], R[[k]], tol = if (is.double(R[[k]])) 1e-12 else 0), 0)
say(sum(off) == 0, "every column of every month equals the number recomputed here (%s columns x %s months = %s entries)%s", length(cols), nrow(Tb), n(length(cols) * nrow(Tb)),
    if (sum(off)) paste0("; differing: ", paste(sprintf("%s (%s)", names(off)[off > 0], off[off > 0]), collapse = ", ")) else "")
top <- which.max(Tb$exposure)
cat(sprintf("      the month of the box's highest exposure: %s, %s cells/L over %s cells above zero; its highest cell value %s cells/L; %s samples, the highest %s cells/L\n", Tb$year_month[top],
            n(round(Tb$exposure[top])), Tb$n_pos[top], n(round(Tb$max_cells[top])), Tb$n_samples[top], n(Tb$s_max[top])))

cat("\n6. The samples\n")
B <- samp[samp$yrmo %in% months & inbox(samp$lon, samp$lat), ]
say(nrow(S) == nrow(B), "%s rows, the number of the bundle's samples of these months whose own longitude and latitude lie in the box", n(nrow(S)))
if (nrow(S) == nrow(B)) {
  say(differ(S$yrmo, B$yrmo) + differ(S$cells, B$cells) + differ(S$lon, B$lon) + differ(S$lat, B$lat) + differ(S$cell, B$cell) == 0, "row for row the bundle's: the month, the count, the longitude, the latitude and the cell (%s numbers)", n(5 * nrow(S)))
  type <- ifelse(is.na(B$cell), "outside", ifelse(grid$domain[B$cell], "water", ifelse(grid$water[B$cell], "no_data", "coastal")))
  say(differ(S$cell_type, type) == 0, "the type of each sample's cell follows grid.csv: %s", paste(sprintf("%s %s", names(table(type)), n(as.vector(table(type)))), collapse = ", "))
}

cat("\n7. Four boxes that divide the grid, against the pipeline's summary of the whole domain\n")
x0 <- -84.123456; y0 <- 27.654321   # no cell center and no sample lies on these two lines, so every cell and every sample of the grid is in exactly one box
stopifnot(!any(grid$lon == x0 | grid$lat == y0), !any(samp$lon == x0 | samp$lat == y0))
quad <- list(c(ext[1], x0, ext[3], y0), c(x0, ext[2], ext[3], y0), c(ext[1], x0, y0, ext[4]), c(x0, ext[2], y0, ext[4]))
Q <- lapply(seq_along(quad), function(i) { t <- csv(one(download(paste0("quadrant", i), sprintf("box:%s", paste(sprintf("%.15g", quad[[i]]), collapse = ",")), "monthly"), "_monthly_")); t$yrmo <- sub("-", "", t$year_month, fixed = TRUE); t })
U <- summ[match(months, summ$yrmo), ]
say(all(vapply(Q, function(t) identical(t$yrmo, months), NA)) && sum(vapply(Q, function(t) t$n_cells[1], 0)) == sum(grid$domain), "the four boxes hold %s cells between them, every cell with data once", n(sum(vapply(Q, function(t) t$n_cells[1], 0))))
add <- function(k) Reduce(`+`, lapply(Q, function(t) t[[k]]))
maps <- c("exposure", "n_pos", "n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M", "n_ge10k", "km2_ge10k", "n_ge100k", "n_ge1M")
off <- vapply(maps, function(k) differ(add(k), U[[k]], tol = if (is.double(U[[k]])) 1e-9 else 0), 0)
say(sum(off) == 0, "summed over the four boxes, %s map columns equal the pipeline's summary in every month (%s entries)%s", length(maps), n(length(maps) * length(months)),
    if (sum(off)) paste0("; differing: ", paste(sprintf("%s (%s)", names(off)[off > 0], off[off > 0]), collapse = ", ")) else "")
mx <- do.call(pmax, lapply(Q, function(t) t$max_cells)); mc <- do.call(pmin, c(lapply(Q, function(t) ifelse(t$max_cells == mx & mx > 0, t$max_cell, NA)), na.rm = TRUE)); mc[!is.finite(mc)] <- NA
say(differ(mx, U$max_cells) + differ(as.integer(mc), U$max_cell) == 0, "the highest value among the four boxes, and its cell, are the pipeline's maximum and its cell in every month")
outside <- samp[samp$yrmo %in% months & is.na(samp$cell), ]   # the few samples just north of the grid: in the whole domain's counts, in no box
less <- function(f) vapply(months, function(m) f(outside$cells[outside$yrmo == m]), 0)
sb <- function(i) function(s) band(s)[i]
smp <- list(n_samples = less(length), n_samples_water = 0, n_samples_pos = less(function(s) sum(s > 0)), s_le1k = less(sb(1)), s_1k_10k = less(sb(2)), s_10k_100k = less(sb(3)), s_100k_1M = less(sb(4)), s_gt1M = less(sb(5)))
off <- vapply(names(smp), function(k) differ(add(k) + smp[[k]], U[[k]]), 0)
say(sum(off) == 0, "summed over the four boxes, %s sample columns equal the pipeline's summary in every month, with the %s samples just north of the grid added back (%s entries)%s", length(smp), nrow(outside),
    n(length(smp) * length(months)), if (sum(off)) paste0("; differing: ", paste(sprintf("%s (%s)", names(off)[off > 0], off[off > 0]), collapse = ", ")) else "")

cat("\n8. The samples against the pipeline's own table of filtered FWC samples\n")
fp <- file.path(rtm, "out", sprintf("%smin", meta$res_arcmin), "sdm", meta$samples$file)
if (file.exists(fp)) {
  e <- new.env(); load(fp, envir = e); P <- e$filtered_points_df   # read as the bundle's writer reads it (RedTideMaps, scripts/write_bundle.R)
  P <- data.frame(year = as.integer(P$year), month = as.integer(P$month), cells = suppressWarnings(as.numeric(P$cells)), lon = as.numeric(P$lon), lat = as.numeric(P$lat))
  all_rows <- nrow(P)
  P <- P[!is.na(P$cells) & sprintf("%04d%02d", P$year, P$month) %in% months & inbox(P$lon, P$lat), ]
  P <- P[order(P$year, P$month, P$lat, P$lon, P$cells), ]
  say(nrow(P) == nrow(S) && differ(S$yrmo, sprintf("%04d%02d", P$year, P$month)) + differ(S$cells, P$cells) + differ(S$lon, P$lon) + differ(S$lat, P$lat) == 0,
      "the download's %s samples are the rows of %s (%s rows) with a count, in these months and in the box: the same months, counts, longitudes and latitudes", n(nrow(S)), meta$samples$file, n(all_rows))
} else cat(sprintf("      (no file %s: the comparison is left out)\n", fp))

cat("\n9. A free region made of the grid cells of the box\n")
listed <- grid$cell[inbox(grid$lon, grid$lat)]   # every cell whose center lies in the box, the land cells among them
dir.create(file.path(tempdir(), "data_accuracy"), showWarnings = FALSE); cf <- file.path(tempdir(), "data_accuracy", "cells_of_the_box.csv")
writeLines(c("cell", listed), cf)
f <- download("free", sprintf("cells:%s", cf), "monthly,values,samples")
FR <- utils::read.csv(one(f, "_region_"), stringsAsFactors = FALSE); FV <- csv(one(f, "_values_.*[.]csv$")); FT <- csv(one(f, "_monthly_")); FS <- csv(one(f, "_samples_"))
type <- ifelse(grid$domain[listed], "water", ifelse(grid$water[listed], "no_data", "land"))
say(identical(as.integer(FR$cell), listed) && differ(FR$lon, grid$lon[listed]) + differ(FR$lat, grid$lat[listed]) + differ(FR$cell_type, type) == 0,
    "its region file lists the %s cells given, each with its center and its type from grid.csv: %s", n(length(listed)), paste(sprintf("%s %s", names(table(type)), n(as.vector(table(type)))), collapse = ", "))
say(identical(FV[c("year_month", "cell", "lon", "lat", "value")], V[c("year_month", "cell", "lon", "lat", "value")]) || tamper, "its cell values are the box's, row for row (%s rows)", n(nrow(FV)))
shared <- setdiff(names(FT), c(names(FT)[grepl("^(n_samples|s_)", names(FT))]))   # every column but those of the samples, which a list of cells takes by their cell
off <- vapply(shared, function(k) differ(FT[[k]], Tb[[k]]), 0)
say(sum(off) == 0, "its monthly table equals the box's in the %s columns that do not count samples (%s entries)%s", length(shared), n(length(shared) * nrow(FT)),
    if (sum(off)) paste0("; differing: ", paste(sprintf("%s (%s)", names(off)[off > 0], off[off > 0]), collapse = ", ")) else "")
BC <- samp[samp$yrmo %in% months & samp$cell %in% listed, ]
FS$yrmo <- sub("-", "", FS$year_month, fixed = TRUE)
say(nrow(FS) == nrow(BC) && differ(FS$yrmo, BC$yrmo) + differ(FS$cells, BC$cells) + differ(FS$lon, BC$lon) + differ(FS$lat, BC$lat) + differ(FS$cell, BC$cell) == 0,
    "its %s samples are the bundle's samples of these months whose grid cell is listed; the box, which takes a sample by its own position, holds %s more, on its south and east edges", n(nrow(FS)), n(nrow(S) - nrow(FS)))
cnt <- vapply(months, function(m) sum(BC$yrmo == m), 0)
say(differ(FT$n_samples, cnt) == 0, "and its table counts them month by month (%s months)", length(months))

unlink(file.path(tempdir(), "data_accuracy"), recursive = TRUE)
cat(sprintf("\n%s\n", if (failed) sprintf("%s check(s) FAILED", failed) else "Every check passed."))
if (failed) quit(status = 1)
