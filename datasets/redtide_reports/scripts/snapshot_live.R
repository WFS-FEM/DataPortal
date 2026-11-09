# The weekly snapshot of the live FWC status page (and, with --tables, the three regional table
# PDFs; with --noaa, NOAA's Gulf forecast page), run by GitHub Actions on Wednesday and Friday nights
# and by hand before a monthly rebuild. Run from datasets/redtide_reports/:
#   Rscript scripts/snapshot_live.R [--tables] [--noaa] [--dry-run]
# A report already stored with the same text is not stored again; a new report date or a changed
# text of the same date is stored as raw/fwc_web/<yyyy>/<yyyymmdd>_live<stamp>.txt with its sidecar.
# Prints one line per item and, last, "REPORT_DATE=<date> NEW=<n>" for the workflow's commit message.
# Exit status: 0 when nothing is new or the files were written; 2 when the page carries no report
# date (the format changed: look at it); 3 when the page could not be fetched.
args <- commandArgs(TRUE)
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
hoard <- "hoard"
stamp <- format(Sys.time(), "%Y%m%d%H%M", tz = "UTC")
dry <- flag("--dry-run")
n_new <- 0L

LIVE_URL <- "https://myfwc.com/research/redtide/statewide/"
NOAA_URL <- "https://coastalscience.noaa.gov/science-areas/habs/hab-forecasts/gulf-of-mexico/"

#' Store a snapshot text unless an identical one exists for the same report date and source stem.
store_snapshot <- function(text, source, yyyy, name_prefix, meta) {
  dir <- file.path("raw", source, yyyy)
  sha <- sha256_string(text)
  existing <- list.files(dir, pattern = paste0("^", name_prefix, ".*\\.json$"), full.names = TRUE)
  for (js in existing) {
    m <- tryCatch(jsonlite::fromJSON(js), error = function(e) NULL)
    if (!is.null(m) && identical(m$sha256_text, sha)) return(list(new = FALSE, path = sub("\\.json$", ".txt", js)))
  }
  stem <- file.path(dir, paste0(name_prefix, stamp))
  if (!dry) write_raw_copy(text, stem, meta)
  list(new = TRUE, path = paste0(stem, ".txt"))
}

# 1. the status page
r <- polite_get(LIVE_URL, hoard, ext = "html", force = TRUE)
if (is.na(r$status) || r$status != 200L || is.na(r$file)) { cat("FETCH FAILED:", LIVE_URL, "status", r$status, "\n"); quit(status = 3) }
raw <- readBin(r$file, "raw", file.info(r$file)$size)
dec <- html_decode(raw, r$content_type)
text <- html_to_text(dec$text)
h <- find_report_headings(text)
h <- h[h$format %in% c("current", "status", "midweek", "summary", "regional"), ]
if (!nrow(h)) { cat("NO REPORT DATE on the page; the format may have changed\n"); quit(status = 2) }
report_date <- max(h$date)
yyyy <- format(report_date, "%Y"); ymd <- format(report_date, "%Y%m%d")
meta <- list(source = "fwc_web", key = paste0("statewide_live_", stamp), page = "statewide_live", url = LIVE_URL, archive_url = NA, archive_timestamp = NA,
             capture_date = format(Sys.Date()), era_guess = "current", snapshot = TRUE, report_date = format(report_date), fetched_at = now_iso(),
             http_status = r$status, final_url = r$final_url, bytes_raw = r$bytes, sha256_raw = r$sha256, charset = dec$charset,
             extractor = "html_to_text", headings = headings_for_sidecar(text), flags = list())
s <- store_snapshot(text, "fwc_web", yyyy, paste0(ymd, "_live"), meta)
cat(sprintf("status page: report of %s, %s (%s)\n", format(report_date), if (s$new) "NEW" else "unchanged", s$path))
n_new <- n_new + s$new

# 2. the regional table PDFs linked from the page
if (flag("--tables")) {
  html <- dec$text
  links <- unique(regmatches(html, gregexpr("/media/[A-Za-z0-9]+/(sw|nw|ec)table[0-9]{4}\\.pdf", html))[[1]])
  for (l in links) {
    reg <- sub("^/media/[A-Za-z0-9]+/(sw|nw|ec)table.*$", "\\1", l)
    url <- paste0("https://myfwc.com", l)
    rp <- polite_get(url, hoard, ext = "pdf")
    if (is.na(rp$status) || rp$status != 200L || is.na(rp$file)) { cat("table", reg, "not fetched (status", rp$status, ")\n"); next }
    ptxt <- pdf_to_text(rp$file)
    pm <- list(source = "fwc_web", key = paste0("table_", reg, "_", ymd), page = "regional_table", region = c(sw = "sw", nw = "nw", ec = "ec")[[reg]], url = url,
               archive_url = NA, archive_timestamp = NA, capture_date = format(Sys.Date()), report_date = format(report_date), fetched_at = now_iso(),
               http_status = rp$status, final_url = rp$final_url, bytes_raw = rp$bytes, sha256_raw = rp$sha256, charset = "pdf", extractor = "pdf_to_text",
               headings = list(), flags = list())
    st <- store_snapshot(ptxt, "fwc_web", yyyy, paste0(ymd, "_", reg, "table_"), pm)
    cat(sprintf("table %s: %s\n", reg, if (st$new) "NEW" else "unchanged"))
    n_new <- n_new + st$new
  }
}

# 3. NOAA's Gulf forecast page (the current conditions text per region)
if (flag("--noaa")) {
  rn <- polite_get(NOAA_URL, hoard, ext = "html", force = TRUE)
  if (is.na(rn$status) || rn$status != 200L || is.na(rn$file)) { cat("NOAA page not fetched (status", rn$status, ")\n") } else {
    nraw <- readBin(rn$file, "raw", file.info(rn$file)$size)
    ntxt <- html_to_text(html_decode(nraw, rn$content_type)$text)
    lines <- strsplit(ntxt, "\n", fixed = TRUE)[[1]]
    i <- grep("^Florida - Current Conditions", lines); j <- grep("^(Texas - Current Conditions|Subscribe to receive HAB updates)", lines)
    block <- if (length(i)) lines[i[1]:(if (length(j[j > i[1]])) min(j[j > i[1]]) - 1L else min(length(lines), i[1] + 40))] else character(0)
    if (!length(block)) cat("NOAA page: no Florida conditions block found\n") else {
      btxt <- paste(block, collapse = "\n")
      issued <- regmatches(btxt, regexpr("Issued: [0-9]{2}-[0-9]{2} [0-9]{2}[AP]M", btxt))
      nm <- list(source = "noaa_web", key = paste0("noaa_web_", stamp), url = NOAA_URL, archive_url = NA, archive_timestamp = NA, capture_date = format(Sys.Date()),
                 report_date = format(Sys.Date()), issued = if (length(issued)) issued else NA, fetched_at = now_iso(), http_status = rn$status, final_url = rn$final_url,
                 bytes_raw = rn$bytes, sha256_raw = rn$sha256, charset = "UTF-8", extractor = "html_to_text", headings = list(), flags = list())
      sn <- store_snapshot(btxt, "noaa_web", format(Sys.Date(), "%Y"), paste0(format(Sys.Date(), "%Y%m%d"), "_noaaweb_"), nm)
      cat(sprintf("NOAA Florida conditions: %s\n", if (sn$new) "NEW" else "unchanged"))
      n_new <- n_new + sn$new
    }
  }
}
cat(sprintf("REPORT_DATE=%s NEW=%d\n", format(report_date), n_new))
