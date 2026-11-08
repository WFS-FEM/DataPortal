# The monthly record compiled by rule from the distinct reports (SCHEMA.md, "The compilation rule").

PRE2001_NOTE <- "No FWC status report existed before 2001; the FWC samples are the record for this month."
GAP_NOTE <- "No FWC status report was retrieved for this month."

split_list <- function(x) if (is.na(x) || !nzchar(x)) character(0) else strsplit(x, ";", fixed = TRUE)[[1]]
join_list <- function(x) paste(unique(x[!is.na(x) & nzchar(x)]), collapse = ";")

#' yes if any yes, no if every stated one is no, else not_stated.
any_yes <- function(v) { v <- v[!is.na(v)]; if (any(v == "yes")) "yes" else if (length(v) && all(v %in% c("no", "not_stated")) && any(v == "no")) "no" else "not_stated" }

#' The months table.
#' @param reports the distinct reports (dedupe_reports()$reports).
#' @param last_yrmo the last month of the record (the month of the latest report by default).
compile_months <- function(reports, last_yrmo = NULL) {
  r <- reports
  r$yrmo <- format(as.Date(r$report_date), "%Y%m")
  if (is.null(last_yrmo)) last_yrmo <- max(r$yrmo)
  ym <- all_yrmo(last_yrmo)
  fwc <- r[r$publisher == "FWC-FWRI", ]
  noaa <- r[r$publisher == "NOAA NOS", ]
  rows <- lapply(ym, function(m) {
    f <- fwc[fwc$yrmo == m, ]; f <- f[order(f$report_date), ]
    n <- noaa[noaa$yrmo == m, ]; n <- n[order(n$report_date), ]
    n_fwc_full <- sum(f$parse_quality == "full")
    tier <- if (m < "200101") "pre2001" else if (nrow(f) >= 2 && n_fwc_full >= 2) "A" else if (nrow(f) >= 1) "B" else if (nrow(n) >= 1) "C" else "D"
    mx <- max_category(f$max_category); mx_id <- if (!is.na(mx)) { cand <- f[f$max_category %in% mx, ]; cand$report_id[nrow(cand)] } else NA_character_
    headline <- if (!is.na(mx_id)) f$key_sentence[f$report_id == mx_id] else if (nrow(f)) f$key_sentence[nrow(f)] else NA_character_
    if (!is.na(headline) && nchar(headline) > 300) headline <- paste0(substr(headline, 1, 297), "...")
    head_id <- if (!is.na(mx_id)) mx_id else if (nrow(f)) f$report_id[nrow(f)] else NA_character_
    nn <- if (nrow(n)) { pr <- n[n$regions %in% c("sw", "nw"), ]; if (nrow(pr)) pr[nrow(pr), ] else n[nrow(n), ] } else NULL
    starts <- as.Date(f$period_start[!is.na(f$period_start)]); ends <- as.Date(f$period_end[!is.na(f$period_end)])
    data.frame(
      yrmo = m, year = as.integer(substr(m, 1, 4)), month = as.integer(substr(m, 5, 6)), coverage_tier = tier,
      n_reports = nrow(f) + nrow(n), n_fwc_web = sum(f$source == "fwc_web"), n_fwc_govdelivery = sum(f$source == "fwc_govdelivery"), n_noaa = nrow(n),
      report_dates = join_list(f$report_date), report_ids = join_list(f$report_id),
      period_start = if (length(starts)) format(min(starts)) else NA_character_, period_end = if (length(ends)) format(max(ends)) else NA_character_,
      max_category = mx, max_category_report_id = mx_id,
      bloom_reported = if (is.na(mx)) NA_character_ else if (mx %in% c("medium", "high")) "yes" else "no",
      bloom_statement_any = any_yes(f$bloom_statement),
      regions = join_list(unlist(lapply(f$regions, split_list))),
      counties_detected = join_list(unlist(lapply(f$counties_detected, split_list))), counties_bloom = join_list(unlist(lapply(f$counties_bloom, split_list))),
      fish_kills_any = any_yes(f$fish_kills), fish_kill_counties = join_list(unlist(lapply(f$fish_kill_counties, split_list))),
      respiratory_any = any_yes(f$respiratory), respiratory_counties = join_list(unlist(lapply(f$respiratory_counties, split_list))),
      headline_quote = headline, headline_report_id = head_id,
      noaa_report_ids = join_list(n$report_id), noaa_condition_quote = if (is.null(nn)) NA_character_ else nn$key_sentence, noaa_condition_report_id = if (is.null(nn)) NA_character_ else nn$report_id,
      note = if (tier == "pre2001") PRE2001_NOTE else if (tier == "D") GAP_NOTE else NA_character_,
      stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

#' The per-region rollup: yrmo x region from the county clauses and the reports' regions.
compile_month_regions <- function(reports, counties, months) {
  fwc <- reports[reports$publisher == "FWC-FWRI", ]
  fwc$yrmo <- format(as.Date(fwc$report_date), "%Y%m")
  cty <- counties
  cty$report_date <- fwc$report_date[match(cty$report_id, fwc$report_id)]
  cty$yrmo <- format(as.Date(cty$report_date), "%Y%m")
  cty <- cty[cty$report_id %in% fwc$report_id, ]
  rows <- list()
  for (m in months$yrmo[months$coverage_tier %in% c("A", "B")]) {
    f <- fwc[fwc$yrmo == m, ]
    for (reg in c("ec", "nw", "sw")) {
      covering <- f[vapply(f$regions, function(x) reg %in% split_list(x), logical(1)), ]
      if (!nrow(covering)) next
      cc <- cty[cty$yrmo == m & cty$region %in% reg, ]
      mx <- max_category(cc$cat_max)
      none_here <- vapply(covering$regions_none, function(x) reg %in% split_list(x), logical(1))
      if (is.na(mx) && (all(covering$max_category %in% "not_detected") || any(none_here))) mx <- "not_detected"
      fk <- covering$fish_kill_counties; fkc <- unlist(lapply(fk, split_list)); fkc <- fkc[county_region(fkc) %in% reg]
      rc <- unlist(lapply(covering$respiratory_counties, split_list)); rc <- rc[county_region(rc) %in% reg]
      rows[[length(rows) + 1]] <- data.frame(
        yrmo = m, region = reg, n_reports = nrow(covering), max_category = mx,
        counties_detected = join_list(cc$county[cc$cat_max != "not_detected"]), counties_bloom = join_list(cc$county[cc$cat_max %in% c("medium", "high")]),
        fish_kills_any = if (length(fkc)) "yes" else any_yes(ifelse(covering$fish_kills == "yes", "not_stated", covering$fish_kills)),
        fish_kill_counties = join_list(fkc),
        respiratory_any = if (length(rc)) "yes" else any_yes(ifelse(covering$respiratory == "yes", "not_stated", covering$respiratory)),
        respiratory_counties = join_list(rc), stringsAsFactors = FALSE)
    }
  }
  if (!length(rows)) return(data.frame())
  out <- do.call(rbind, rows)
  out[order(out$yrmo, out$region), ]
}

#' The sources table.
sources_table <- function(reports) {
  s <- data.frame(
    id = c("fwc_web", "fwc_govdelivery", "noaa_habofs"),
    label = c("FWC-FWRI Red Tide Current Status page (archived captures and weekly snapshots)",
              "FWC-FWRI red tide status bulletins (GovDelivery)",
              "NOAA NOS Harmful Algal Bloom Operational Forecast System bulletins (NCEI archive)"),
    short = c("FWC status page", "FWC bulletin", "NOAA HAB-OFS bulletin"),
    kind = c("primary", "primary", "second"),
    home_url = c("https://myfwc.com/research/redtide/statewide/", "https://content.govdelivery.com/accounts/FLFFWCC/bulletins/",
                 "https://www.ncei.noaa.gov/access/metadata/landing-page/bin/iso?id=gov.noaa.nodc:NOS-HABOFS-FL-TX"),
    note = c("Weekly Friday report with a Wednesday update; captures from the Internet Archive's Wayback Machine, the live page from the dataset's own snapshots.",
             "The same reports sent by email; the public bulletin pages, found through the Wayback Machine's index of the account.",
             "Twice-weekly bulletins for Southwest, Northwest and East Florida, 2004 to 2021; one PDF per issue."),
    stringsAsFactors = FALSE)
  s$n_reports <- vapply(s$id, function(id) sum(reports$source == id), integer(1))
  s$date_from <- vapply(s$id, function(id) if (any(reports$source == id)) min(reports$report_date[reports$source == id]) else NA_character_, character(1))
  s$date_to <- vapply(s$id, function(id) if (any(reports$source == id)) max(reports$report_date[reports$source == id]) else NA_character_, character(1))
  s
}

#' meta.json.
notes_meta <- function(version, months, reports, copies, sources, parser_versions, repo = "WFS-FEM/WFS-Portal", path = "datasets/redtide_reports/data") {
  list(schema_version = "1.0", notes_id = "redtide_reports",
       title = "Florida red tide status reports: a monthly record from FWC and NOAA bulletins",
       title_short = "FWC red tide reports",   # the heading of the viewer's box
       version = version, built_at = now_iso(),
       months = list(first = months$yrmo[1], last = months$yrmo[nrow(months)], n = nrow(months)),
       sources = lapply(seq_len(nrow(sources)), function(i) as.list(sources[i, c("id", "label", "kind", "home_url", "n_reports", "date_from", "date_to")])),
       counts = list(n_reports = nrow(reports), n_copies = nrow(copies),
                     n_months_with_fwc = sum(months$coverage_tier %in% c("A", "B")), n_months_noaa_only = sum(months$coverage_tier == "C"),
                     n_months_gap = sum(months$coverage_tier == "D"), n_months_pre2001 = sum(months$coverage_tier == "pre2001")),
       citation = list(cff = "CITATION.cff", doi = NULL),
       license = "Provisional: scripts MIT; the compiled tables' license is settled at version 1.0; FWC text is a Florida public record, NOAA text a US Government work.",
       provenance = list(repo = repo, path = path, parser_versions = parser_versions))
}
