# Parsing a stored copy: the dispatch by source. A copy of FWC's page may hold several dated
# reports (a midweek update beside the Friday report); a bulletin or a NOAA PDF holds one.

#' Parse one stored copy from its sidecar.
#' @return list(reports = data frame (one row per report found, with the copy's columns in front),
#'   counties = data frame of county clauses keyed by copy_key and section)
parse_copy <- function(sidecar) {
  m <- jsonlite::fromJSON(sidecar, simplifyVector = FALSE)
  text <- read_text_utf8(sub("[.]json$", ".txt", sidecar))   # the text sits beside its sidecar
  nn <- function(x) if (is.null(x) || length(x) == 0 || (length(x) == 1 && is.na(x))) NA_character_ else as.character(x)
  copy <- data.frame(source = m$source, copy_key = m$key, text_path = m$text_path, url = m$url, archive_url = nn(m$archive_url),
                     archive_timestamp = nn(m$archive_timestamp), sha256_text = m$sha256_text, n_chars = m$n_chars,
                     copy_flags = paste(unlist(m$flags), collapse = ";"), stringsAsFactors = FALSE)
  results <- list()
  if (m$source == "noaa_habofs") {
    results[[1]] <- parse_noaa_text(text, m)
  } else if (m$source == "fwc_govdelivery") {
    d <- if (!is.na(nn(m$report_date)) && nzchar(nn(m$report_date))) as.Date(m$report_date) else as.Date(NA)
    h <- find_report_headings(text)
    fmt <- if (nrow(h)) h$format[1] else if (!is.na(d) && d >= as.Date("2019-01-01")) "current" else "status"
    if (is.na(d) && nrow(h)) d <- h$date[1]
    lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
    lines <- lines[!grepl("sent this bulletin at|Having trouble viewing this email|^Red Tide (Status Update|Report|Midweek Update)", lines)]
    if (!is.na(d)) results[[1]] <- parse_fwc_section(list(format = fmt, date = d, heading = nn(m$title), lines = lines[nzchar(trimws(lines))]), text)
  } else {
    cap <- nn(m$archive_timestamp)
    secs <- split_report_sections(text, year_hint = if (is.na(cap)) NA else as.integer(substr(cap, 1, 4)), month_hint = if (is.na(cap)) NA else as.integer(substr(cap, 5, 6)))
    for (s in secs) results[[length(results) + 1]] <- parse_fwc_section(s, text)
  }
  if (!length(results)) return(list(reports = data.frame(), counties = data.frame()))
  reports <- do.call(rbind, lapply(seq_along(results), function(i) cbind(copy, section = i, results[[i]]$report, stringsAsFactors = FALSE)))
  counties <- do.call(rbind, lapply(seq_along(results), function(i) {
    cc <- results[[i]]$counties
    if (!nrow(cc)) return(NULL)
    cbind(copy_key = m$key, section = i, report_date = results[[i]]$report$report_date, cc, stringsAsFactors = FALSE)
  }))
  if (is.null(counties)) counties <- data.frame()
  list(reports = reports, counties = counties)
}
