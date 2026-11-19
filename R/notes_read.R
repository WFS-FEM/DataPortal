# The notes contract: a folder of CSV and JSON with a manifest that gives a product one row of
# qualitative notes per month, with the reports behind it and their links (schema notes 1.x; the
# first dataset is datasets/redtide_reports/, SCHEMA.md there). The reader is pure: it knows the
# folder, not the dataset's code, so the same folder can later be fetched from a standalone
# repository or shipped inside a bundle.

#' Read a notes folder.
#' @param dir    the folder (months.csv, reports.csv, meta.json, manifest.csv and the rest).
#' @param verify check every file against manifest.csv (as the bundles are checked).
#' @return list(id, dir, meta, months, month_regions, reports, counties, copies, sources, links)
read_notes <- function(dir, verify = TRUE) {
  req <- c("meta.json", "months.csv", "reports.csv", "sources.csv", "manifest.csv")
  miss <- req[!file.exists(file.path(dir, req))]
  if (length(miss)) stop("The notes folder ", dir, " lacks ", paste(miss, collapse = ", "), call. = FALSE)
  if (verify) {
    v <- verify_bundle(dir)
    if (!v$ok) stop("The notes folder ", dir, " does not match its manifest (mismatched: ", paste(v$mismatched, collapse = ", "), "; missing: ", paste(v$missing, collapse = ", "), "; extra: ", paste(v$extra, collapse = ", "), ")", call. = FALSE)
  }
  meta <- check_notes_schema(dir)
  rd <- function(f, required = TRUE) {
    p <- file.path(dir, f)
    if (!file.exists(p)) { if (required) stop("No ", f, " in ", dir, call. = FALSE) else return(NULL) }
    utils::read.csv(p, stringsAsFactors = FALSE, colClasses = "character", na.strings = "NA", encoding = "UTF-8", fileEncoding = "UTF-8", check.names = FALSE)
  }
  months <- rd("months.csv")
  if (anyDuplicated(months$yrmo)) stop("months.csv of ", dir, " repeats a month", call. = FALSE)
  list(id = meta$notes_id, dir = dir, meta = meta, months = months, month_regions = rd("month_regions.csv", FALSE),
       reports = rd("reports.csv"), counties = rd("report_counties.csv", FALSE), copies = rd("copies.csv", FALSE),
       sources = rd("sources.csv"), links = rd("third_party_links.csv", FALSE))
}

#' The schema version of a notes folder, checked against the major version this code reads.
check_notes_schema <- function(dir, major = 1L) {
  meta <- jsonlite::fromJSON(file.path(dir, "meta.json"), simplifyVector = TRUE)
  v <- as.integer(strsplit(as.character(meta$schema_version), "[.]")[[1]])
  if (is.na(v[1]) || v[1] != major) stop("The notes folder's schema is ", meta$schema_version, "; this code reads notes ", major, ".x", call. = FALSE)
  meta
}

#' Everything about one month: its row, its FWC reports in date order, its NOAA bulletins, its third-party links.
notes_for_month <- function(notes, yrmo) {
  row <- notes$months[notes$months$yrmo == yrmo, ]
  if (nrow(row) != 1) return(NULL)
  ids <- function(x) if (is.na(x) || !nzchar(x)) character(0) else strsplit(x, ";", fixed = TRUE)[[1]]
  rep <- notes$reports[notes$reports$report_id %in% ids(row$report_ids), ]
  rep <- rep[order(rep$report_date), ]
  noaa <- notes$reports[notes$reports$report_id %in% ids(row$noaa_report_ids), ]
  noaa <- noaa[order(noaa$report_date), ]
  links <- if (is.null(notes$links)) NULL else notes$links[notes$links$yrmo == yrmo, ]
  regions <- if (is.null(notes$month_regions)) NULL else notes$month_regions[notes$month_regions$yrmo == yrmo, ]
  list(row = row, reports = rep, noaa = noaa, links = links, regions = regions)
}

#' The display lines of a month: a list of list(key, value, links) where links is a data frame
#' (text, href, title) or NULL. The module renders them; the tests read them. The same number of
#' lines in every tier, so the box keeps its height.
#' @param show_regions the regions shown by name (the product's domain); the others are named in one line.
notes_lines <- function(notes, yrmo, show_regions = c("sw", "nw")) {
  m <- notes_for_month(notes, yrmo)
  if (is.null(m)) return(list(list(key = "FWC reports", value = "no month", links = NULL)))
  row <- m$row
  lab <- function(x, empty = "none named") if (is.na(x) || !nzchar(x)) empty else gsub(";", ", ", x)
  cat_label <- function(x) if (is.na(x)) "not stated" else c(not_detected = "not detected", background = "background", very_low = "very low", low = "low", medium = "medium", high = "high")[[x]]
  yn <- function(v, counties) if (is.na(v) || v == "not_stated") "not stated" else if (v == "no") "none reported" else paste0("reported", if (!is.na(counties) && nzchar(counties)) paste0(" (", gsub(";", ", ", counties), ")") else "")
  # a page capture is opened at its archived copy (the live page shows the current week); a bulletin or a PDF at its own URL
  href_of <- function(r) ifelse(r$source == "fwc_web" & !is.na(r$archive_url) & nzchar(r$archive_url), r$archive_url, r$url)
  rep_links <- if (nrow(m$reports)) data.frame(text = format(as.Date(m$reports$report_date), "%b %e"), href = href_of(m$reports),
                                              title = ifelse(m$reports$source == "fwc_web", "FWC status page, archived copy (Internet Archive)", ifelse(m$reports$source == "fwc_govdelivery", "FWC bulletin (GovDelivery)", m$reports$source)), stringsAsFactors = FALSE) else NULL
  tier <- row$coverage_tier
  header_val <- if (tier == "pre2001") "none existed before 2001" else if (tier == "D") "none retrieved for this month" else if (tier == "C") "none retrieved; NOAA bulletins only" else
    sprintf("%d report%s:", nrow(m$reports), if (nrow(m$reports) == 1) "" else "s")   # the dates follow as links
  headline <- if (!is.na(row$headline_quote) && nzchar(row$headline_quote)) paste0("“", row$headline_quote, "”") else if (!is.na(row$note)) row$note else "no quote"
  head_link <- if (!is.na(row$headline_report_id) && nzchar(row$headline_report_id)) { r <- m$reports[m$reports$report_id == row$headline_report_id, ]; if (nrow(r)) data.frame(text = format(as.Date(r$report_date), "%b %e, %Y"), href = href_of(r), title = r$source, stringsAsFactors = FALSE) else NULL } else NULL
  other_regions <- if (!is.null(m$regions) && nrow(m$regions)) m$regions[!(m$regions$region %in% show_regions), ] else NULL
  other_txt <- if (!is.null(other_regions) && nrow(other_regions)) paste0("East coast: ", cat_label(other_regions$max_category[1])) else ""
  # a bloom month can hold a dozen NOAA bulletins: the latest four are linked, the count says how many there were
  n_noaa <- nrow(m$noaa); shown <- if (n_noaa > 4) m$noaa[(n_noaa - 3):n_noaa, ] else m$noaa
  noaa_val <- if (n_noaa) sprintf("%d bulletin%s%s", n_noaa, if (n_noaa == 1) "" else "s", if (n_noaa > 4) " (the latest four linked)" else "") else "none"
  noaa_links <- if (n_noaa) data.frame(text = format(as.Date(shown$report_date), "%b %e"), href = shown$url, title = "NOAA HAB-OFS bulletin (PDF)", stringsAsFactors = FALSE) else NULL
  third <- if (!is.null(m$links) && nrow(m$links)) data.frame(text = paste0(m$links$host, " (", format(as.Date(m$links$report_date), "%b %e"), ")"), href = m$links$url, title = m$links$note, stringsAsFactors = FALSE) else NULL
  list(
    list(key = "FWC reports", value = header_val, links = rep_links),
    list(key = "Headline", value = headline, links = head_link),
    list(key = "Highest concentration", value = if (tier %in% c("A", "B")) paste0(cat_label(row$max_category), if (!is.na(row$bloom_reported) && row$bloom_reported == "yes") " (bloom)" else "", if (nzchar(other_txt)) paste0("; ", other_txt) else "") else "not stated", links = NULL),
    list(key = "Counties", value = if (tier %in% c("A", "B")) lab(row$counties_detected, "none named") else "not stated", links = NULL),
    list(key = "Fish kills", value = if (tier %in% c("A", "B")) yn(row$fish_kills_any, row$fish_kill_counties) else "not stated", links = NULL),
    list(key = "Respiratory irritation", value = if (tier %in% c("A", "B")) yn(row$respiratory_any, row$respiratory_counties) else "not stated", links = NULL),
    list(key = "NOAA HAB-OFS", value = if (nrow(m$noaa) && !is.na(row$noaa_condition_quote)) paste0(noaa_val, ": “", row$noaa_condition_quote, "”") else noaa_val, links = noaa_links),
    list(key = "Other copies", value = if (is.null(third)) "none" else "reproductions", links = third))
}

#' The title of the notes box (the dataset's short title).
notes_title <- function(notes) if (is.null(notes$meta$title_short)) "Agency reports" else notes$meta$title_short

#' The display lines of a month as plain text, for a drawing that cannot carry links (the dashboard
#' export of issue #2): "key: value" with the texts of the links, which are the report dates, in
#' place of the links. The dates follow a value that ends with a colon; otherwise they stand in
#' parentheses after it; the copies on other sites are named alone.
notes_text_lines <- function(notes, yrmo, show_regions = c("sw", "nw")) {
  one <- function(l) {
    links <- if (!is.null(l$links) && nrow(l$links)) paste(l$links$text, collapse = ", ") else ""
    v <- l$value
    if (nzchar(links)) {
      latest <- grepl(" (the latest four linked)", v, fixed = TRUE)
      v <- sub(" (the latest four linked)", "", v, fixed = TRUE)
      v <- if (grepl(":$", v)) paste(v, links) else if (identical(l$key, "Other copies")) links else sprintf("%s (%s%s)", v, if (latest) "latest: " else "", links)
    }
    gsub(" +", " ", paste0(l$key, ": ", v))
  }
  vapply(notes_lines(notes, yrmo, show_regions), one, character(1))
}
