# The review checks (scripts/05_checks.R): the coverage by tier, a second extraction that never
# calls the era parsers, the regression against the hand-made 17-month table of RedTideMaps, the
# liveness of the links, and the stratified audit sample. The cross-check against the FWC sample
# database lives in R/crosscheck.R.

# Coverage --------------------------------------------------------------------------------------

#' Months by coverage tier and year, from data/months.csv.
coverage_by_year <- function(months) {
  t <- as.data.frame.matrix(table(months$year, months$coverage_tier))
  t <- cbind(year = as.integer(rownames(t)), t)
  rownames(t) <- NULL
  t
}

# The second extraction ----------------------------------------------------------------------------

#' A bag-of-sentences reading of a report's section text that shares nothing with the era parsers
#' but the vocabularies: the highest category word in any non-speculative sentence about
#' concentrations, the counties in such sentences, and the impacts by keyword and negation.
second_extraction <- function(section_text) {
  s <- split_sentences(gsub("\n", " ", section_text))
  s <- s[!grepl("\\b(forecast|predict|possible|may |could |expected|next [0-9.]+ days)", s, ignore.case = TRUE)]
  conc <- s[grepl("concentration|cells/l|cells per liter|cells/liter|\\blevels?\\b", s, ignore.case = TRUE) & !grepl("fish kill|respiratory", s, ignore.case = TRUE)]
  words <- c("very low" = "very_low", "background" = "background", "medium" = "medium", "high" = "high", "low" = "low")
  found <- character(0); cts <- character(0)
  for (x in conc) {
    xl <- tolower(x)
    neg <- grepl("\\bnot (observed|detected|present)\\b|did not contain|were not observed", xl)
    hit <- names(words)[vapply(names(words), function(w) grepl(paste0("\\b", w, "\\b"), xl), logical(1))]
    if ("very low" %in% hit && !grepl("\\b(?<!very )low\\b", xl, perl = TRUE)) hit <- setdiff(hit, "low")
    if (length(hit) && !neg) { found <- c(found, words[hit]); cts <- c(cts, find_counties(x)) }
    if (neg && !length(hit)) found <- c(found, "not_detected")
  }
  bloom_phrase <- any(grepl("bloom (concentrations?|levels?)[^.]*(were|was) (present|observed|detected|found) in", s, ignore.case = TRUE))
  if (bloom_phrase) found <- c(found, "medium")
  statewide_none <- any(grepl("not observed in samples collected statewide|was not observed statewide|not detected (statewide|in any samples)", s, ignore.case = TRUE))
  negated_any <- any(grepl("\\bnot (detected|observed|found|present)\\b|did not contain|contained no\\b|^no (karenia|k\\. brevis)|was absent|were absent", s, ignore.case = TRUE))
  if (!length(found) && (statewide_none || negated_any)) found <- "not_detected"
  imp <- function(pattern) {
    h <- s[grepl(pattern, s, ignore.case = TRUE)]
    if (!length(h)) return("not_stated")
    neg <- grepl("\\bno (reports? of |new reports? of )?(fish kill|respiratory|dead fish)|not reported|not been (reported|received)|were not reported|: none", h, ignore.case = TRUE)
    if (any(!neg)) "yes" else "no"
  }
  list(max_category = max_category(found), counties = unique(cts), fish_kills = imp("fish kill|dead fish|fish mortalit"), respiratory = imp("respiratory irritation"))
}

#' The section text of a report from its preferred copy (the same sectioning as the parser; the
#' reading of the fields is what the second extraction does independently).
report_section_text <- function(report) {
  text <- read_text_utf8(report$text_path)
  if (report$source == "noaa_habofs") return(text)
  if (report$source == "fwc_govdelivery") return(text)
  cap <- report$archive_timestamp
  secs <- split_report_sections(text, year_hint = if (is.na(cap)) NA else as.integer(substr(cap, 1, 4)), month_hint = if (is.na(cap)) NA else as.integer(substr(cap, 5, 6)))
  k <- as.integer(report$section)
  if (k <= length(secs)) paste(secs[[k]]$lines, collapse = "\n") else text
}

#' Run the second extraction over the FWC reports and list the disagreements.
second_extraction_check <- function(reports) {
  fwc <- reports[reports$publisher == "FWC-FWRI", ]
  rows <- lapply(seq_len(nrow(fwc)), function(i) {
    r <- fwc[i, ]
    s <- tryCatch(second_extraction(report_section_text(r)), error = function(e) NULL)
    if (is.null(s)) return(NULL)
    det <- split_list(r$counties_detected)
    data.frame(report_id = r$report_id, era = r$era, text_path = r$text_path,
               max_parser = r$max_category, max_second = s$max_category, max_agree = identical(ifelse(is.na(r$max_category), "NA", r$max_category), ifelse(is.na(s$max_category), "NA", s$max_category)),
               fk_parser = r$fish_kills, fk_second = s$fish_kills, fk_agree = r$fish_kills == s$fish_kills,
               ri_parser = r$respiratory, ri_second = s$respiratory, ri_agree = r$respiratory == s$respiratory,
               counties_parser = paste(det, collapse = ";"), counties_second = paste(s$counties, collapse = ";"),
               counties_agree = setequal(det, s$counties), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out$any_disagree <- !(out$max_agree & out$fk_agree & out$ri_agree & out$counties_agree)
  out
}

# The 17-month regression --------------------------------------------------------------------------

#' Read the rows of the "Monthly evidence" table of the hand-made evidence table (markdown).
read_17month_table <- function(md_path) {
  lines <- readLines(md_path, encoding = "UTF-8", warn = FALSE)
  rows <- grep("^\\| 20[0-9]{2}-[0-9]{2} \\| \\[", lines, value = TRUE)
  rows <- rows[seq_len(grep("^## Sources and notes", lines) - 1)[seq_len(length(rows))] > 0]
  # keep the rows of the first table only (before "## Sources and notes")
  cut <- grep("^## Sources and notes", lines)
  first <- grep("^\\| 20[0-9]{2}-[0-9]{2} \\| \\[", lines)
  first <- first[first < cut]
  rows <- lines[first]
  cells <- lapply(rows, function(r) { x <- strsplit(sub("^\\| ", "", sub(" \\|$", "", r)), " \\| ")[[1]]; x })
  cells <- cells[vapply(cells, length, integer(1)) == 6]
  tab <- as.data.frame(do.call(rbind, cells), stringsAsFactors = FALSE)
  names(tab) <- c("month", "link", "quote", "concentrations", "fish_kills", "respiratory")
  tab$label <- sub("^\\[([^]]*)\\].*$", "\\1", tab$link)
  tab$url <- sub("^\\[[^]]*\\]\\(([^)]*)\\).*$", "\\1", tab$link)
  tab$gd_id <- govdelivery_id(tab$url)
  tab$label_date <- vapply(tab$label, function(l) format(parse_date_any(l)), character(1))
  tab$source_type <- ifelse(!is.na(tab$gd_id), "fwc_govdelivery", ifelse(grepl("start1.org", tab$url), "start", ifelse(grepl("flylife", tab$url), "flylife", ifelse(grepl("sfwmd", tab$url), "sfwmd", ifelse(grepl("flickr", tab$url), "flickr", "other")))))
  tab$hand_fish_kills <- ifelse(grepl("^Not stated|^Not verified", tab$fish_kills), "not_stated", ifelse(grepl("^“No fish kills", tab$fish_kills), "no", "yes"))
  tab$hand_respiratory <- ifelse(grepl("^Not stated|^Not verified", tab$respiratory), "not_stated", ifelse(grepl("^Yes", tab$respiratory), "yes", "other"))
  tab
}

#' The county ranges of a concentrations cell: "Pinellas background–low (9 samples); Hillsborough background–medium (5); ...".
hand_county_ranges <- function(cell) {
  cell <- gsub("<br>", " ", cell)
  parts <- strsplit(cell, ";")[[1]]
  rows <- list()
  for (p in parts) {
    m <- regmatches(p, regexec(paste0(COUNTY_REGEX, "[^;()]*?\\b(background|very low|low|medium|high)(\\s*[–-]\\s*(background|very low|low|medium|high))?\\b[^;()]*(\\(([0-9]+)( samples?)?\\))?"), p, ignore.case = TRUE))[[1]]
    if (length(m) < 3 || !nzchar(m[2])) next
    cats <- c(m[3], if (nzchar(m[5])) m[5])
    cats <- CATEGORY_PHRASES[tolower(cats)]
    n <- if (length(m) >= 7 && nzchar(m[7])) as.integer(m[7]) else NA_integer_
    rows[[length(rows) + 1]] <- data.frame(county = norm_county(FL_COUNTIES$county[match(tolower(norm_county(m[2])), tolower(FL_COUNTIES$county))]),
                                           cat_min = CATEGORIES[min(CATEGORY_RANK[cats])], cat_max = CATEGORIES[max(CATEGORY_RANK[cats])], n_samples = n, stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(data.frame(county = character(0), cat_min = character(0), cat_max = character(0), n_samples = integer(0)))
  do.call(rbind, rows)
}

#' The regression: every row of the hand table against the dataset.
#' @return list(table = one row per hand row, links = the third-party rows for data/third_party_links.csv)
regression_17month <- function(md_path, reports, counties, copies) {
  hand <- read_17month_table(md_path)
  out <- list(); links <- list()
  for (i in seq_len(nrow(hand))) {
    h <- hand[i, ]
    if (h$source_type != "fwc_govdelivery") {
      links[[length(links) + 1]] <- data.frame(report_date = h$label_date, yrmo = gsub("-", "", h$month), host = sub("^https?://(www\\.)?([^/]+)/.*$", "\\2", h$url), url = h$url,
                                               note = paste0(h$source_type, " copy named in the RedTideMaps 17-month evidence table (", h$label, ")"), stringsAsFactors = FALSE)
      out[[length(out) + 1]] <- data.frame(month = h$month, label = h$label, source_type = h$source_type, gd_id = NA, report_id = NA, date_match = NA, quote_found = NA,
                                           n_counties_hand = nrow(hand_county_ranges(h$concentrations)), n_counties_match = NA, fish_kills_hand = h$hand_fish_kills, fish_kills_ours = NA,
                                           respiratory_hand = h$hand_respiratory, respiratory_ours = NA, note = "third-party copy: link only", stringsAsFactors = FALSE)
      next
    }
    cp <- copies[grepl(paste0("gd_", h$gd_id, "#"), copies$copy_id), ]
    rid <- if (nrow(cp)) cp$report_id[1] else NA_character_
    r <- if (!is.na(rid)) reports[reports$report_id == rid, ] else NULL
    quote_found <- NA; date_match <- NA; n_match <- NA; fk <- NA; ri <- NA; note <- ""
    if (!is.null(r) && nrow(r)) {
      texts <- vapply(cp$text_path, function(p) tryCatch(read_text_utf8(p), error = function(e) ""), character(1))
      frags <- strsplit(gsub("[“”\"]", "", h$quote), "…|\\.\\.\\.")[[1]]
      frags <- trimws(frags); frags <- frags[nchar(frags) >= 8]
      quote_found <- all(vapply(frags, function(f) any(grepl(f, texts, fixed = TRUE)), logical(1)))
      date_match <- !is.na(h$label_date) && h$label_date == r$report_date
      hc <- hand_county_ranges(h$concentrations)
      oc <- counties[counties$report_id == rid, ]
      if (nrow(hc)) {
        n_match <- sum(vapply(seq_len(nrow(hc)), function(k) {
          o <- oc[oc$county == hc$county[k], ]
          nrow(o) > 0 && any(o$cat_min == hc$cat_min[k] & o$cat_max == hc$cat_max[k] & (is.na(hc$n_samples[k]) | is.na(o$n_samples) | as.integer(o$n_samples) == hc$n_samples[k]))
        }, logical(1)))
      } else n_match <- 0L
      fk <- r$fish_kills; ri <- r$respiratory
      if (!quote_found) note <- "quote not found verbatim in the stored text"
    } else note <- "bulletin not in the dataset"
    out[[length(out) + 1]] <- data.frame(month = h$month, label = h$label, source_type = "fwc_govdelivery", gd_id = h$gd_id, report_id = rid, date_match = date_match, quote_found = quote_found,
                                         n_counties_hand = nrow(hand_county_ranges(h$concentrations)), n_counties_match = n_match, fish_kills_hand = h$hand_fish_kills, fish_kills_ours = fk,
                                         respiratory_hand = h$hand_respiratory, respiratory_ours = ri, note = note, stringsAsFactors = FALSE)
  }
  list(table = do.call(rbind, out), links = if (length(links)) do.call(rbind, links) else data.frame(report_date = character(0), yrmo = character(0), host = character(0), url = character(0), note = character(0)))
}

# Liveness -------------------------------------------------------------------------------------------

#' HTTP status of each URL (HEAD, then GET when HEAD is refused), politely.
liveness_check <- function(urls, hoard = "hoard") {
  urls <- unique(urls[!is.na(urls) & nzchar(urls)])
  st <- vapply(urls, function(u) {
    wait_for_host(url_host(u))
    h <- curl::new_handle(useragent = USER_AGENT, nobody = TRUE, followlocation = TRUE, timeout = 60, failonerror = FALSE)
    r <- tryCatch(curl::curl_fetch_memory(u, handle = h), error = function(e) NULL)
    .fetch_state$last[[url_host(u)]] <- Sys.time()
    if (is.null(r)) return(NA_integer_)
    if (!(r$status_code %in% c(200L, 404L, 410L))) {   # a server that refuses HEAD (405, 403, Cloudflare's 522) gets a ranged GET
      h2 <- curl::new_handle(useragent = USER_AGENT, followlocation = TRUE, timeout = 60, failonerror = FALSE, range = "0-2047")
      r2 <- tryCatch(curl::curl_fetch_memory(u, handle = h2), error = function(e) NULL)
      if (!is.null(r2)) return(as.integer(r2$status_code))
    }
    as.integer(r$status_code)
  }, integer(1))
  data.frame(url = urls, status = unname(st), checked_at = now_iso(), stringsAsFactors = FALSE)
}

# The audit sample ----------------------------------------------------------------------------------

AUDIT_COLUMNS <- c("stratum", "report_id", "report_date", "source", "era", "text_path", "section", "url", "archive_url",
                   "max_category", "county_categories", "bloom_statement", "fish_kills", "fish_kill_counties", "respiratory", "respiratory_counties", "key_sentence", "parse_flags")

#' A stratified sample of reports for the manual audit (decision D7, 40 reports): the FWC eras grouped
#' three ways (current; status with summary and report; regional with midweek) by bloom reported or
#' not, six per stratum, and four NOAA bulletins; the seed fixed so the sample is reproducible.
#' With a previous sample (read_audit_notes), the same reports are kept in the same order, their
#' parsed fields refreshed from `reports`, and Holden's columns carried by report id: the sample he
#' read stays his after a parser change, with no resampling.
audit_sample <- function(reports, per_stratum = 6, noaa_n = 4, seed = 20261106, previous = NULL) {
  if (!is.null(previous)) {
    r <- reports[match(previous$report_id, reports$report_id), , drop = FALSE]
    gone <- previous$report_id[is.na(r$report_id)]
    if (length(gone)) stop("audit sample: reports no longer in the dataset: ", paste(gone, collapse = ", "), call. = FALSE)
    r$stratum <- previous$stratum
    picks <- r[, AUDIT_COLUMNS]
    picks$holden_ok <- previous$holden_ok; picks$holden_note <- previous$holden_note
    rownames(picks) <- NULL
    return(picks)
  }
  set.seed(seed)
  r <- reports
  grp <- c(current = "current", status = "status", summary = "status", report = "status", regional = "regional", regional2 = "regional", midweek = "regional", habofs = "noaa")
  r$stratum <- ifelse(r$publisher == "NOAA NOS", "noaa", paste(grp[r$era], ifelse(r$bloom_reported %in% "yes", "bloom", "no_bloom"), sep = "_"))
  picks <- do.call(rbind, lapply(split(r, r$stratum), function(g) g[sample(nrow(g), min(if (g$stratum[1] == "noaa") noaa_n else per_stratum, nrow(g))), ]))
  picks <- picks[order(picks$stratum, picks$report_date), AUDIT_COLUMNS]
  picks$holden_ok <- ""; picks$holden_note <- ""
  rownames(picks) <- NULL
  picks
}

#' The audit sample as it comes back from Holden's spreadsheet: a byte-order mark stripped; the bytes
#' decoded as UTF-8 when they are valid UTF-8, else as Windows-1252, which is what Excel on Windows
#' writes when it saves the sheet (it also drops the quotes and reformats the dates, which does not
#' matter: only stratum, report_id, holden_ok and holden_note are taken; the parsed fields are
#' refreshed by audit_sample()). Every character typed in the sheet comes back as typed.
read_audit_notes <- function(file) {
  raw <- readBin(file, what = "raw", n = file.info(file)$size)
  if (length(raw) >= 3 && identical(raw[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) raw <- raw[-(1:3)]
  txt <- rawToChar(raw[raw != as.raw(13L)])
  if (validUTF8(txt)) Encoding(txt) <- "UTF-8" else txt <- iconv(txt, from = "CP1252", to = "UTF-8")
  d <- utils::read.csv(text = txt, stringsAsFactors = FALSE, colClasses = "character", na.strings = character(0), check.names = FALSE, encoding = "UTF-8")
  need <- c("stratum", "report_id", "holden_ok", "holden_note")
  if (!all(need %in% names(d))) stop("the audit file lacks the columns ", paste(setdiff(need, names(d)), collapse = ", "), call. = FALSE)
  d <- d[nzchar(trimws(d$report_id)), need]
  d$holden_ok <- trimws(d$holden_ok); d$holden_note <- trimws(d$holden_note)
  rownames(d) <- NULL
  d
}
