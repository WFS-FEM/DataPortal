# Step 2 of the build: fetch every candidate copy into hoard/ and store its text under raw/.
# Run from datasets/redtide_reports/ after scripts/01_census.R:
#   Rscript scripts/02_fetch.R [--sources fwc_web,fwc_govdelivery,noaa_habofs] [--years 2001:2026] [--limit N] [--force]
# Resumable: a copy whose text and sidecar exist for the same URL is not fetched again. Writes
# checks/raw_index.csv (one row per stored copy), checks/census_reports.csv (reports per month and
# source, by the dates the texts carry) and checks/fig_census_reports.png.
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
sources <- strsplit(opt("--sources", "fwc_web,fwc_govdelivery,noaa_habofs"), ",")[[1]]
years <- if (!is.null(opt("--years"))) eval(parse(text = opt("--years"))) else 1985:2100
limit <- as.integer(opt("--limit", "0"))
force <- flag("--force")
hoard <- "hoard"
t0 <- Sys.time()
say <- function(...) cat(sprintf("[%5.0f s] ", as.numeric(difftime(Sys.time(), t0, units = "secs"))), sprintf(...), "\n", sep = "")
load_or <- function(file) if (file.exists(file)) read_csv_chr(file) else data.frame()

run_source <- function(name, cand, fetch_fn, year_col) {
  if (!nrow(cand)) { say("%s: no candidates", name); return(invisible(NULL)) }
  cand <- cand[as.integer(substr(cand[[year_col]], 1, 4)) %in% years, , drop = FALSE]
  if (limit > 0) cand <- head(cand, limit)
  say("%s: %d copies to store", name, nrow(cand))
  n_new <- 0L; n_fail <- 0L
  for (i in seq_len(nrow(cand))) {
    res <- tryCatch(fetch_fn(cand[i, ], hoard, force = force), error = function(e) { message("  ERROR ", cand$key[i], ": ", conditionMessage(e)); NULL })
    if (is.null(res)) n_fail <- n_fail + 1L else if (!res$cached) n_new <- n_new + 1L
    if (i %% 50 == 0 || i == nrow(cand)) say("  %s %d/%d (new %d, failed %d)", name, i, nrow(cand), n_new, n_fail)
  }
  invisible(NULL)
}

if ("fwc_web" %in% sources) run_source("fwc_web", load_or(file.path(hoard, "candidates_fwc_web.csv")), fetch_fwc_web_copy, "capture_date")
if ("fwc_govdelivery" %in% sources) {
  gd <- load_or(file.path(hoard, "candidates_fwc_govdelivery.csv"))
  if (nrow(gd)) { gd <- gd[gd$kind %in% c("report", "midweek"), ]; gd$year_key <- ifelse(is.na(gd$report_date) | !nzchar(gd$report_date), gd$first_capture, gd$report_date) }
  run_source("fwc_govdelivery", gd, fetch_govdelivery_copy, "year_key")
}
if ("noaa_habofs" %in% sources) {
  noaa <- load_or(file.path(hoard, "candidates_noaa_habofs.csv"))
  if (nrow(noaa)) noaa <- noaa[noaa$in_scope %in% c("TRUE", TRUE) & !is.na(noaa$report_date) & nzchar(noaa$report_date), ]
  run_source("noaa_habofs", noaa, fetch_noaa_copy, "report_date")
}

say("the raw index and the census of stored reports")
idx <- raw_index_from_disk()
dir.create("checks", showWarnings = FALSE)
write_csv_lf(idx, "checks/raw_index.csv")
# reports per month by the dates the texts carry: FWC page captures contribute every dated heading
# of a report format (not the map caption), bulletins their report date, NOAA bulletins their date
web <- idx[idx$source == "fwc_web" & nzchar(idx$heading_dates), ]
web_dates <- unique(unlist(strsplit(web$heading_dates, ";", fixed = TRUE)))
gd <- idx[idx$source == "fwc_govdelivery" & !is.na(idx$report_date), ]
noaa <- idx[idx$source == "noaa_habofs" & !is.na(idx$report_date), ]
ym <- all_yrmo()
cnt <- function(d) as.integer(table(factor(format(as.Date(d), "%Y%m"), levels = ym)))
tab <- data.frame(yrmo = ym, year = as.integer(substr(ym, 1, 4)), month = as.integer(substr(ym, 5, 6)),
                  fwc_web_days = cnt(web_dates), fwc_web_captures = cnt(web$text_path[0]),
                  fwc_govdelivery = cnt(unique(gd$report_date)), noaa_habofs = cnt(noaa$report_date), stringsAsFactors = FALSE)
names(tab)[names(tab) == "fwc_web_days"] <- "fwc_web_days"
fwc_dates_all <- unique(c(web_dates, gd$report_date))
tab$fwc_report_dates <- cnt(fwc_dates_all)
write_csv_lf(tab, "checks/census_reports.csv")
census_figure(tab, "checks/fig_census_reports.png", title = "Stored reports per month by source (by the dates the texts carry)")
by_year <- aggregate(cbind(fwc_web_days, fwc_govdelivery, noaa_habofs, fwc_report_dates) ~ year, tab, sum)
by_year$months_any_fwc <- tapply(tab$fwc_report_dates > 0, tab$year, sum)
names(by_year)[2] <- "fwc_web_report_dates"
print(by_year, row.names = FALSE)
say("stored copies: %s", paste(names(table(idx$source)), table(idx$source), collapse = ", "))
say("done")
