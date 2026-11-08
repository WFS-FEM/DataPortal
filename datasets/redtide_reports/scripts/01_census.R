# Step 1 of the build: the census of candidate reports per source, before any text is read.
# Run from datasets/redtide_reports/:
#   Rscript scripts/01_census.R [--sources fwc_web,fwc_govdelivery,noaa_habofs] [--no-titles] [--force-cdx]
# Writes hoard/candidates_<source>.csv (one row per candidate copy), checks/census_candidates.csv
# (counts per month and source), checks/fig_census_candidates.png, checks/noaa_accessions.csv and
# checks/govdelivery_near_misses.csv. Every fetch goes through the hoard, so a rerun costs seconds
# except for new work; --no-titles lists the GovDelivery URLs without reading their titles.
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
sources <- strsplit(opt("--sources", "fwc_web,fwc_govdelivery,noaa_habofs"), ",")[[1]]
hoard <- "hoard"
dir.create("checks", showWarnings = FALSE)
t0 <- Sys.time()
say <- function(...) cat(sprintf("[%5.0f s] ", as.numeric(difftime(Sys.time(), t0, units = "secs"))), sprintf(...), "\n", sep = "")

load_or <- function(file) if (file.exists(file)) read_csv_chr(file) else data.frame()

if ("fwc_web" %in% sources) tryCatch({
  say("fwc_web: the CDX captures of the four homes of the status page")
  web <- candidates_fwc_web(hoard, force = flag("--force-cdx"))
  write_csv_lf(web, file.path(hoard, "candidates_fwc_web.csv"))
  say("fwc_web: %d distinct captures, %d capture days, %s to %s", nrow(web), length(unique(web$capture_date)), min(web$capture_date), max(web$capture_date))
  print(table(page = web$page, year = substr(web$capture_date, 1, 4)))
}, error = function(e) say("fwc_web FAILED: %s", conditionMessage(e)))
web <- load_or(file.path(hoard, "candidates_fwc_web.csv"))

if ("fwc_govdelivery" %in% sources) tryCatch({
  say("fwc_govdelivery: the CDX list of FLFFWCC bulletins%s", if (flag("--no-titles")) "" else " and their titles from the live pages")
  # bulletin ids known from elsewhere: the hand-made 17-month table and seeds/govdelivery_ids.txt (one id per line)
  seeds <- character(0)
  if (file.exists("checks/regression_17month_source.md")) seeds <- c(seeds, read_17month_table("checks/regression_17month_source.md")$gd_id)
  if (file.exists("seeds/govdelivery_ids.txt")) seeds <- c(seeds, trimws(readLines("seeds/govdelivery_ids.txt", warn = FALSE)))
  seeds <- unique(seeds[!is.na(seeds) & nzchar(seeds) & !grepl("^#", seeds)])
  say("  seeded ids from the hand table and seeds/: %d", length(seeds))
  gd <- candidates_govdelivery(hoard, titles = !flag("--no-titles"), seed_ids = seeds, force = flag("--force-cdx"))
  write_csv_lf(gd, file.path(hoard, "candidates_fwc_govdelivery.csv"))
  say("fwc_govdelivery: %d bulletins in the index", nrow(gd))
  if (!flag("--no-titles")) {
    say("  titles read: %d; red tide reports %d, midweek %d, other red tide %d; not fetched (status): %s",
        sum(!is.na(gd$title)), sum(gd$kind %in% "report"), sum(gd$kind %in% "midweek"), sum(gd$kind %in% "other_redtide"),
        paste(names(table(gd$http_status[is.na(gd$title)])), table(gd$http_status[is.na(gd$title)]), collapse = ", "))
    near <- gd[gd$kind %in% "other_redtide" | (is.na(gd$kind) & grepl("algae|algal|bloom|fish kill|karenia", tolower(gd$title))), ]
    write_csv_lf(near[, c("id", "url", "title", "sent_at", "kind")], "checks/govdelivery_near_misses.csv")
    say("  near misses written: %d", nrow(near))
    print(table(year = substr(gd$report_date[gd$kind %in% c("report", "midweek")], 1, 4)))
  }
}, error = function(e) say("fwc_govdelivery FAILED: %s", conditionMessage(e)))
gd <- load_or(file.path(hoard, "candidates_fwc_govdelivery.csv"))

if ("noaa_habofs" %in% sources) tryCatch({
  say("noaa_habofs: the NCEI accessions of the HAB-OFS collection")
  acc <- ncei_habofs_accessions(hoard, force = flag("--force-cdx"))
  write_csv_lf(acc, "checks/noaa_accessions.csv")
  say("noaa_habofs: %d accessions; listing their bulletin PDFs", nrow(acc))
  noaa <- candidates_noaa(hoard, accessions = acc$accession)
  write_csv_lf(noaa, file.path(hoard, "candidates_noaa_habofs.csv"))
  say("noaa_habofs: %d PDFs, %d in the Florida regions, %s to %s", nrow(noaa), sum(noaa$in_scope),
      min(noaa$report_date, na.rm = TRUE), max(noaa$report_date, na.rm = TRUE))
  print(table(region = noaa$region, year = substr(noaa$report_date, 1, 4)))
}, error = function(e) say("noaa_habofs FAILED: %s", conditionMessage(e)))
noaa <- load_or(file.path(hoard, "candidates_noaa_habofs.csv"))
if (nrow(noaa)) noaa$in_scope <- noaa$in_scope %in% c("TRUE", TRUE)

say("the census table and figure")
tab <- census_table(web, gd, noaa)
write_csv_lf(tab, "checks/census_candidates.csv")
census_figure(tab, "checks/fig_census_candidates.png")
by_year <- aggregate(cbind(fwc_web_days, fwc_govdelivery, noaa_habofs) ~ year, tab, sum)
by_year$months_any_fwc <- tapply((tab$fwc_web_days + tab$fwc_govdelivery) > 0, tab$year, sum)
by_year$months_noaa_only <- tapply((tab$fwc_web_days + tab$fwc_govdelivery) == 0 & tab$noaa_habofs > 0, tab$year, sum)
print(by_year, row.names = FALSE)
say("done")
