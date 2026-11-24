# Generate the fixture bundle tests/testthat/fixtures/mini_bundle/ on the bundle schema 1.0 of
# RedTideMaps: a 6 x 5 grid (one land column, one no-data column: the "Atlantic-side box"), one
# layer "mini", the twelve months of 2024 (2024-01 all zero, 2024-02 with values and samples,
# 2024-03 to 2024-12 placeholders after the last sample month). The output is tracked; test-bundle_read.R asserts its manifest matches its files,
# so a hand edit without regeneration fails. Run from the repository root:
#   Rscript tests/testthat/fixtures/make_mini_bundle.R
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), "..", "..", ".."), winslash = "/"))
  stop("Run from the repository root", call. = FALSE)
})
source(file.path(.root, "R", "fetch.R"))   # md5_lf, md5_string, write_json_lf
dir <- file.path(.root, "tests", "testthat", "fixtures", "mini_bundle")
unlink(dir, recursive = TRUE)
for (d in c("values/mini", "summary", "samples")) dir.create(file.path(dir, d), recursive = TRUE, showWarnings = FALSE)

fmt_num <- function(x) { s <- sprintf("%.15g", x); bad <- !is.na(x) & is.finite(x) & (suppressWarnings(as.numeric(s)) != x); s[bad] <- sprintf("%.17g", x[bad]); s[is.na(x)] <- NA; s }
write_csv_lf <- function(df, file, quote = "character") {
  df <- as.data.frame(df, stringsAsFactors = FALSE); is_chr <- vapply(df, is.character, logical(1))
  for (j in seq_along(df)) if (is.double(df[[j]])) df[[j]] <- fmt_num(df[[j]])
  q <- if (identical(quote, "character")) { if (any(is_chr)) which(is_chr) else FALSE } else FALSE
  con <- file(file, open = "wb"); on.exit(close(con)); utils::write.csv(df, con, row.names = FALSE, quote = q, na = "NA", eol = "\n")
}
write_text_lf <- function(lines, file) { con <- file(file, open = "wb"); on.exit(close(con)); writeLines(lines, con, sep = "\n") }

# The grid: 6 columns x 5 rows, extent -83..-82 E, 26..26.5 N (1/6 degree cells, 1/10 degree rows: a toy, not the real cell size).
ncols <- 6L; nrows <- 5L; xmin <- -83; xmax <- -82; ymin <- 26; ymax <- 26.5
dx <- (xmax - xmin) / ncols; dy <- (ymax - ymin) / nrows
cell <- seq_len(ncols * nrows); row <- (cell - 1L) %/% ncols + 1L; col <- (cell - 1L) %% ncols + 1L
lon <- xmin + (col - 0.5) * dx; lat <- ymax - (row - 0.5) * dy
water <- col != 1L                          # column 1 is land
domain <- water & col != ncols              # column 6 is water without data (the box)
km2 <- rep(c(17.2, 17.3, 17.4, 17.5, 17.6), each = ncols)[cell]
grid <- data.frame(cell = cell, row = row, col = col, lon = lon, lat = lat, water = water, domain = domain, km2 = km2,
                   depth_m = ifelse(water, 10 + cell, NA_real_), nearshore = ifelse(water, col == 2L, NA), atlantic = col == ncols)
nm <- 12L
months <- data.frame(yrmo = sprintf("2024%02d", 1:nm), year = 2024L, month = 1:nm, index = 1:nm,
                     label = sprintf("2024-%02d", 1:nm), placeholder = (1:nm) > 2)
layers <- data.frame(id = "mini", name = "A toy layer, cells/L", units = "cells/L", encoding = "long_sparse",
                     file_pattern = "values/mini/<yyyy>.csv", summary_file = "summary/mini.csv", total_column = "exposure", fill = 0,
                     precision = "15 significant digits, 17 where 15 do not round-trip", description = "the fixture of the WFS-Portal tests")
# Values: 2024-02 only, four domain cells with one value per class above 1k and one below.
vals <- data.frame(yrmo = "202402", cell = c(8L, 9L, 10L, 14L, 15L), value = c(500, 5000, 50000, 500000, 5e6))
stopifnot(all(domain[vals$cell]))
M <- matrix(0, length(cell), nm, dimnames = list(NULL, months$yrmo)); M[!domain, ] <- NA
M[cbind(vals$cell, match(vals$yrmo, months$yrmo))] <- vals$value
bands <- function(v) { v <- v[!is.na(v) & v > 0]; c(length(v), tabulate(cut(v, c(0, 1e3, 1e4, 1e5, 1e6, Inf), labels = FALSE, include.lowest = TRUE), 5)) }
b <- t(apply(M[domain, ], 2, bands))
mx <- apply(M[domain, ], 2, max); wmx <- apply(M[domain, ], 2, which.max)
# Samples: 2024-02 has six (two zero), 2024-01 one zero sample; 2024-03 none (the placeholder).
samples <- data.frame(year = 2024L, month = c(1L, 2L, 2L, 2L, 2L, 2L, 2L), cells = c(0, 0, 0, 2000, 20000, 200000, 2e6),
                      lon = lon[c(9, 8, 9, 9, 10, 14, 15)], lat = lat[c(9, 8, 9, 9, 10, 14, 15)], cell = c(9L, 8L, 9L, 9L, 10L, 14L, 15L))
samples$water <- water[samples$cell]
samples <- samples[order(samples$year, samples$month, samples$lat, samples$lon, samples$cells), ]; rownames(samples) <- NULL
sb <- function(m) { s <- samples[samples$month == m, ]; p <- s$cells[s$cells > 0]; c(nrow(s), sum(s$water), length(p), tabulate(cut(p, c(0, 1e3, 1e4, 1e5, 1e6, Inf), labels = FALSE, include.lowest = TRUE), 5)) }
sm <- t(sapply(1:nm, sb))
ge10k <- sapply(1:nm, function(m) { s <- samples[samples$month == m & samples$cells >= 1e4, ]; c(nrow(s), sum(M[cbind(s$cell, m)] > 0)) })
rest <- function(x, fill) c(x, rep(fill, nm - length(x)))
summ <- data.frame(yrmo = months$yrmo, year = 2024L, month = 1:nm, use = rest(c("pred", "hybrid"), "pred"), hybrid_changed = rest(c(FALSE, TRUE), FALSE),
                   n_changed = rest(c(0L, 2L), 0L), hull_span_km = rest(c(0, 40.5), NA_real_), hull_flagged = rest(c(FALSE, FALSE), NA),
                   fit_status = rest(c("none", "fitted"), "none"), converged = rest(c(NA, TRUE), NA), viirs_status = rest(c("no_coverage", "positive"), "no_coverage"),
                   n_samples = sm[, 1], n_samples_water = sm[, 2], n_samples_pos = sm[, 3],
                   s_le1k = sm[, 4], s_1k_10k = sm[, 5], s_10k_100k = sm[, 6], s_100k_1M = sm[, 7], s_gt1M = sm[, 8],
                   samples_ge10k = ge10k[1, ], in_ge10k = ge10k[2, ],
                   exposure = colSums(M[domain, ]), n_pos = b[, 1], n_le1k = b[, 2], n_1k_10k = b[, 3], n_10k_100k = b[, 4], n_100k_1M = b[, 5], n_gt1M = b[, 6],
                   n_ge10k = colSums(M[domain, ] >= 1e4), km2_ge10k = colSums((M[domain, ] >= 1e4) * km2[domain]),
                   n_ge100k = colSums(M[domain, ] >= 1e5), n_ge1M = colSums(M[domain, ] >= 1e6),
                   max_cells = as.numeric(mx), max_cell = ifelse(mx > 0, which(domain)[wmx], NA_integer_), stringsAsFactors = FALSE)
for (k in c("n_pos", "n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M", "n_ge10k", "n_ge100k", "n_ge1M", "max_cell", "n_samples", "n_samples_water", "n_samples_pos", "s_le1k", "s_1k_10k", "s_10k_100k", "s_100k_1M", "s_gt1M", "samples_ge10k", "in_ge10k")) summ[[k]] <- as.integer(summ[[k]])
style <- list(schema_version = "1.0", units = "cells/L",
              palette = list(type = "ramp", anchors = c("white", "purple", "blue", "darkblue", "cyan", "green", "darkgreen", "yellow", "orange", "red", "darkred"),
                             bias = 2, breaks = list(zero = 0, first_colored = 10000, step = 10000, last = 4000000), above = "darkred"),
              bands = list(breaks = list(0, 1000, 10000, 100000, 1000000, "Inf"), right_closed = TRUE,
                           columns = c("n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M"),
                           sample_columns = c("s_le1k", "s_1k_10k", "s_10k_100k", "s_100k_1M", "s_gt1M"),
                           labels = c("<= 1k", "1k to 10k", "10k to 100k", "100k to 1M", "> 1M")),
              codes = list(use = list(hybrid = "VIIRS clip, hull footprint added inside the nearshore set", pred = "hull-clipped prediction (no satellite coverage)"),
                           fit_status = list(fitted = "a model was fit", none = "no fit attempted"),
                           viirs_status = list(positive = "VIIRS layer with detections", no_coverage = "outside the VIIRS era")))
amd5 <- data.frame(yrmo = months$yrmo, file = paste0("toy__", months$yrmo, ".asc"), bytes = rest(c(100L, 120L), 100L),
                   md5 = vapply(months$yrmo, md5_string, character(1)), stringsAsFactors = FALSE)
meta <- list(schema_version = "1.0", bundle_id = "mini_toy", product = "mini", product_name = "Mini", res_arcmin = 10,
             grid = list(ncols = ncols, nrows = nrows, xllcorner = xmin, yllcorner = ymin, cellsize = dx, nodata = -3.4e+38, crs = "EPSG:4326",
                         extent = c(xmin, xmax, ymin, ymax), n_cells = length(cell), n_water = sum(water), n_domain = sum(domain),
                         domain_rule = "water cells outside the last column", cell_order = "row-major from the northwest corner",
                         template = "none (a fixture)", atlantic_box = list(lon_gt = xmax - dx, lat_gt = ymin)),
             months = list(first = "202401", last = "202412", n = nm, last_data = "202402", n_placeholder = nm - 2L),
             samples = list(file_pattern = "samples/fwc_<yyyy>.csv", source = "a fixture", file = "none", date_from = "2024-01-01", date_to = "2024-02-28",
                            n_rows_filtered = nrow(samples), n_rows_bundle = nrow(samples), last_month = "202402", coordinate_note = "exact doubles"),
             nearshore = list(rule = "toy", n_cells = sum(grid$nearshore %in% TRUE), km2 = round(sum(km2[grid$nearshore %in% TRUE]))),
             clipping = list(hybrid = 1, viirs = 0, hybrid_modis = 0, modis = 0, pred = nm - 1L, hybrid_changed = 1, hull_flagged = 0),
             source = list(repo = "none", branch = "none", ascii_dir = "none", ascii_commit = "unknown", ascii_dirty = NA, ascii_md5 = md5_string(paste0(amd5$md5, collapse = "")),
                           head_commit = "unknown", schema_url = NULL),
             build = list(built_at = "2024-03-01T00:00:00Z", r_version = "fixture", raster_version = "fixture", writer = "tests/testthat/fixtures/make_mini_bundle.R",
                          run_log = NULL, mode = "standalone", toggles = list(write_bundle = TRUE)),
             cfg = list(res = 10, styr = 2024, enyr = 2024))
write_text_lf("* text eol=lf", file.path(dir, ".gitattributes"))
write_text_lf(c("# mini_toy", "", "A fixture bundle on the RedTideMaps bundle schema 1.0 for the WFS-Portal tests (tests/testthat/fixtures/make_mini_bundle.R)."), file.path(dir, "SCHEMA.md"))
write_csv_lf(grid, file.path(dir, "grid.csv")); write_csv_lf(months, file.path(dir, "months.csv")); write_csv_lf(layers, file.path(dir, "layers.csv"))
write_csv_lf(vals, file.path(dir, "values", "mini", "2024.csv"), quote = FALSE)
write_csv_lf(summ, file.path(dir, "summary", "mini.csv")); write_csv_lf(samples, file.path(dir, "samples", "fwc_2024.csv")); write_csv_lf(amd5, file.path(dir, "ascii_md5.csv"))
write_json_lf(style, file.path(dir, "style.json")); write_json_lf(meta, file.path(dir, "meta.json"))
files <- sort(setdiff(list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE), "manifest.csv"), method = "radix")
m <- md5_lf(file.path(dir, files))
write_csv_lf(data.frame(file = files, bytes = m$bytes, md5 = m$md5, stringsAsFactors = FALSE), file.path(dir, "manifest.csv"))
cat("mini_bundle written:", length(files) + 1, "files\n")
