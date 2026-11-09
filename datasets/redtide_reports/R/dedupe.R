# From parsed copies to distinct reports. A report is identified by its publisher, its date and its
# scope (statewide for FWC, the region for NOAA). Several copies of one FWC report exist (page
# captures on different days, the GovDelivery bulletin); the preferred copy is the one whose parse
# carries the most (county clauses, then impacts stated, then the longest key sentence), ties to the
# latest capture. Copies whose parses disagree on the maximum category or an impact are flagged.

#' Distinct reports and their copies from the parsed rows of scripts/03_parse.R.
#' @param parsed hoard/parsed_reports.csv as a data frame (character columns).
#' @return list(reports = one row per distinct report with the preferred copy's fields, copies = one row per copy)
dedupe_reports <- function(parsed) {
  p <- parsed
  p$publisher <- ifelse(p$source == "noaa_habofs", "NOAA NOS", "FWC-FWRI")
  p$scope <- ifelse(p$source == "noaa_habofs", ifelse(nzchar(p$regions), p$regions, "na"), "statewide")
  p <- p[!is.na(p$report_date) & nzchar(p$report_date), ]
  p$report_id <- ifelse(p$publisher == "NOAA NOS", paste0("noaa_", gsub("-", "", p$report_date), "_", p$scope), paste0("fwc_", gsub("-", "", p$report_date)))
  p$copy_id <- paste0(p$copy_key, "#", p$section)
  p$n_county_rows <- ifelse(is.na(p$county_categories) | !nzchar(p$county_categories), 0L, lengths(strsplit(p$county_categories, ";", fixed = TRUE)))
  p$richness <- p$n_county_rows * 10 + (p$fish_kills != "not_stated") + (p$respiratory != "not_stated") + (p$bloom_statement != "not_stated") + pmin(nchar(ifelse(is.na(p$key_sentence), "", p$key_sentence)), 300) / 1000
  p$cap <- ifelse(is.na(p$archive_timestamp) | !nzchar(p$archive_timestamp), "99999999999999", p$archive_timestamp)
  p <- p[order(p$report_id, -p$richness, p$cap, decreasing = FALSE), ]
  p <- p[order(p$report_id, -p$richness, -as.numeric(p$cap)), ]
  p$preferred <- !duplicated(p$report_id)
  pref <- p[p$preferred, ]
  key_fields <- c("max_category", "fish_kills", "respiratory", "bloom_statement")
  agree <- vapply(seq_len(nrow(p)), function(i) {
    q <- pref[pref$report_id == p$report_id[i], key_fields][1, ]
    all(mapply(function(a, b) identical(ifelse(is.na(a), "NA", a), ifelse(is.na(b), "NA", b)), p[i, key_fields], q))
  }, logical(1))
  p$agrees_with_preferred <- ifelse(agree, "yes", "no")
  n_cop <- table(p$report_id)
  pref$n_copies <- as.integer(n_cop[pref$report_id])
  pref$copy_ids <- vapply(pref$report_id, function(id) paste(p$copy_id[p$report_id == id], collapse = ";"), character(1))
  pref$copies_disagree <- vapply(pref$report_id, function(id) any(p$agrees_with_preferred[p$report_id == id] == "no"), logical(1))
  copies <- p[, c("copy_id", "report_id", "source", "url", "archive_url", "archive_timestamp", "text_path", "section", "sha256_text", "n_chars", "preferred", "agrees_with_preferred", "copy_flags")]
  copies$preferred <- ifelse(copies$preferred, "yes", "no")
  copies <- copies[order(copies$report_id, copies$archive_timestamp), ]
  rownames(copies) <- NULL
  reports <- pref[order(pref$report_date, pref$report_id), ]
  rownames(reports) <- NULL
  list(reports = reports, copies = copies)
}
