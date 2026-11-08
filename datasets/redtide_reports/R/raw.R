# The stored copies: one text file and one JSON sidecar per retrieved copy of a report, under
# raw/<source>/<yyyy>/. A copy is a capture of FWC's page (which may hold more than one dated report),
# a GovDelivery bulletin page, or a NOAA bulletin PDF. The text is the extractor's output, unedited;
# the sidecar says where it came from and what it is.

#' The folder of a copy's files and its name stem, by source.
raw_stem <- function(source, yyyy, name) file.path("raw", source, yyyy, name)

#' Write a copy: the text (LF, UTF-8) and its sidecar. Returns the text path.
write_raw_copy <- function(text, stem, meta) {
  txt <- paste0(stem, ".txt"); js <- paste0(stem, ".json")
  write_text_lf(strsplit(text, "\n", fixed = TRUE)[[1]], txt)
  meta$text_path <- txt
  meta$sha256_text <- sha256_string(text)
  meta$n_chars <- nchar(text, type = "chars")
  meta$extractor_version <- EXTRACTOR_VERSION
  write_json_lf(meta, js)
  txt
}

#' Is this copy already stored for this URL (resumable runs)?
raw_exists <- function(stem, url) {
  js <- paste0(stem, ".json")
  if (!file.exists(js) || !file.exists(paste0(stem, ".txt"))) return(FALSE)
  m <- tryCatch(jsonlite::fromJSON(js), error = function(e) NULL)
  !is.null(m) && identical(m$url, url)
}

#' The dated report headings of a text as a list for the sidecar.
headings_for_sidecar <- function(text) {
  h <- find_report_headings(text)
  if (!nrow(h)) return(list())
  lapply(seq_len(nrow(h)), function(i) list(format = h$format[i], date = format(h$date[i]), start = h$start[i]))
}

#' Fetch and store one capture of FWC's status page (one row of candidates_fwc_web.csv).
#' The raw (unrewritten) capture first; when the archive has none, the rewritten page with its
#' toolbar removed by the extractor (flag wb_rewritten).
#' @return a one-row data frame for checks/raw_index.csv, or NULL when nothing could be fetched.
fetch_fwc_web_copy <- function(row, hoard = "hoard", force = FALSE) {
  cap <- row$archive_timestamp
  stem <- raw_stem("fwc_web", substr(cap, 1, 4), sprintf("%s_wb%s", substr(cap, 1, 8), cap))
  if (!force && raw_exists(stem, sub(":80/", "/", row$original, fixed = TRUE))) return(raw_index_row(stem, "fwc_web", row$key, cached = TRUE))
  flags <- character(0)
  r <- polite_get(row$url, hoard, ext = "html")
  used <- row$url
  if (is.na(r$status) || r$status != 200L || is.na(r$file)) {
    r <- polite_get(row$page_url, hoard, ext = "html"); used <- row$page_url; flags <- c(flags, "wb_rewritten")
  }
  if (is.na(r$status) || r$status != 200L || is.na(r$file)) return(NULL)
  raw <- readBin(r$file, "raw", file.info(r$file)$size)
  dec <- html_decode(raw, r$content_type)
  text <- html_to_text(dec$text)
  h <- headings_for_sidecar(text)
  if (!length(h)) flags <- c(flags, "no_date")
  if (nchar(text) < 500) flags <- c(flags, "text_short")
  # url: the page as it was addressed then (":80" dropped); archive_url: the archived page a reader opens; fetch_url: the raw capture read here
  meta <- list(source = "fwc_web", key = row$key, page = row$page, url = sub(":80/", "/", row$original, fixed = TRUE), archive_url = row$page_url, fetch_url = used,
               archive_timestamp = cap, capture_date = row$capture_date, era_guess = row$era_guess,
               fetched_at = now_iso(), http_status = r$status, final_url = r$final_url, bytes_raw = r$bytes,
               sha256_raw = r$sha256, charset = dec$charset, extractor = "html_to_text", headings = h, flags = flags)
  write_raw_copy(text, stem, meta)
  raw_index_row(stem, "fwc_web", row$key)
}

#' Fetch and store one GovDelivery bulletin (one row of candidates_fwc_govdelivery.csv, red tide kinds only).
fetch_govdelivery_copy <- function(row, hoard = "hoard", force = FALSE) {
  rd <- row$report_date
  yyyy <- if (!is.na(rd) && nzchar(rd)) substr(rd, 1, 4) else substr(row$first_capture, 1, 4)
  name <- if (!is.na(rd) && nzchar(rd)) sprintf("%s_gd%s", gsub("-", "", rd), row$id) else sprintf("nodate_gd%s", row$id)
  stem <- raw_stem("fwc_govdelivery", yyyy, name)
  if (!force && raw_exists(stem, row$url)) return(raw_index_row(stem, "fwc_govdelivery", row$key, cached = TRUE))
  flags <- character(0)
  has_archive <- !is.na(row$archive_url) && nzchar(row$archive_url) && !is.na(row$first_capture) && nzchar(row$first_capture)
  r <- polite_get(row$url, hoard, ext = "html"); used <- row$url
  if ((is.na(r$status) || r$status != 200L || is.na(r$file)) && has_archive) { r <- polite_get(row$archive_url, hoard, ext = "html"); used <- row$archive_url; flags <- c(flags, "from_wayback") }
  if (is.na(r$status) || r$status != 200L || is.na(r$file)) return(NULL)
  if (isTRUE(row$seeded == "TRUE" | row$seeded == TRUE)) flags <- c(flags, "seeded_id")
  raw <- readBin(r$file, "raw", file.info(r$file)$size)
  dec <- html_decode(raw, r$content_type)
  text <- strip_govdelivery_boilerplate(html_to_text(dec$text))
  if (is.na(rd) || !nzchar(rd)) flags <- c(flags, "no_date")
  if (!is.na(row$title_date) && nzchar(row$title_date) && !is.na(row$sent_date) && nzchar(row$sent_date) && row$title_date != row$sent_date) flags <- c(flags, "title_sent_mismatch")
  if (nchar(text) < 300) flags <- c(flags, "text_short")
  meta <- list(source = "fwc_govdelivery", key = row$key, id = row$id, url = row$url, archive_url = if (has_archive) wayback_page_url(row$first_capture, row$url) else NA, fetch_url = used,
               archive_timestamp = if (has_archive) row$first_capture else NA, title = row$title, sent_at = row$sent_at, title_date = row$title_date,
               sent_date = row$sent_date, report_date = rd, kind = row$kind, fetched_at = now_iso(), http_status = r$status,
               final_url = r$final_url, bytes_raw = r$bytes, sha256_raw = r$sha256, charset = dec$charset,
               extractor = "html_to_text+strip_govdelivery_boilerplate", headings = headings_for_sidecar(text), flags = flags)
  write_raw_copy(text, stem, meta)
  raw_index_row(stem, "fwc_govdelivery", row$key)
}

#' Fetch and store one NOAA HAB-OFS bulletin PDF (one row of candidates_noaa_habofs.csv).
fetch_noaa_copy <- function(row, hoard = "hoard", force = FALSE) {
  yyyy <- substr(row$report_date, 1, 4)
  stem <- raw_stem("noaa_habofs", yyyy, sub("\\.pdf$", "", row$file, ignore.case = TRUE))
  if (!force && raw_exists(stem, row$url)) return(raw_index_row(stem, "noaa_habofs", row$key, cached = TRUE))
  r <- polite_get(row$url, hoard, ext = "pdf")
  if (is.na(r$status) || r$status != 200L || is.na(r$file)) return(NULL)
  text <- pdf_to_text_columns(r$file)
  flags <- character(0)
  if (nchar(text) < 200) flags <- c(flags, "noaa_scanned_empty")
  meta <- list(source = "noaa_habofs", key = row$key, url = row$url, archive_url = NA, accession = row$accession, version = row$version,
               file = row$file, region = row$region, seq = row$seq, report_date = row$report_date, fetched_at = now_iso(),
               http_status = r$status, final_url = r$final_url, bytes_raw = r$bytes, sha256_raw = r$sha256, charset = "pdf",
               extractor = "pdf_to_text_columns", headings = list(), flags = flags)
  write_raw_copy(text, stem, meta)
  raw_index_row(stem, "noaa_habofs", row$key)
}

#' One row of checks/raw_index.csv from a stored copy's sidecar.
raw_index_row <- function(stem, source, key, cached = FALSE) {
  m <- jsonlite::fromJSON(paste0(stem, ".json"), simplifyVector = FALSE)
  h <- m$headings
  dates <- if (length(h)) vapply(h, function(x) x$date, character(1)) else character(0)
  formats <- if (length(h)) vapply(h, function(x) x$format, character(1)) else character(0)
  data.frame(source = source, key = key, text_path = m$text_path, report_date = if (!is.null(m$report_date)) m$report_date else NA_character_,
             heading_dates = paste(dates, collapse = ";"), heading_formats = paste(formats, collapse = ";"),
             n_chars = m$n_chars, sha256_text = m$sha256_text, flags = paste(unlist(m$flags), collapse = ";"),
             cached = cached, stringsAsFactors = FALSE)
}

#' Read every sidecar under raw/ into one data frame (the raw index rebuilt from disk).
raw_index_from_disk <- function() {
  js <- list.files("raw", pattern = "\\.json$", recursive = TRUE, full.names = TRUE)
  if (!length(js)) return(data.frame())
  rows <- lapply(js, function(f) raw_index_row(sub("\\.json$", "", f), jsonlite::fromJSON(f)$source, jsonlite::fromJSON(f)$key))
  out <- do.call(rbind, rows)
  out[order(out$source, out$text_path), ]
}
