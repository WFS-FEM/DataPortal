# Parsing FWC's status reports: a page capture or a bulletin is split into dated sections (one per
# report it holds), and each section is read for its regions, county concentration clauses, bloom
# statement, fish kills, respiratory irritation, sampling period and key sentence. The grammar of
# the county clauses changed over the years; one tokenizer covers them: inside a sentence, counties
# form groups and every run of concentration categories is owned by the group it follows when a
# verb joins them ("Sarasota County contained very low concentrations") and by the group it precedes
# otherwise ("background to high concentrations in 18 samples collected from Pinellas County").
# Anything the tokenizer cannot place is flagged, never guessed.

PARSER_VERSION_FWC <- "3"

#' Lines that end a report's section (links, maps, phone line, footers) when they open a line.
FOOTER_MARKERS <- c("^The FWRI Red Tide Status Line", "^Reports are (generally )?updated on Friday", "^Latest Red Tide Status Report",
                    "^Regional Status Reports and Maps", "^Previous (Regional |Red Tide )*Status Reports", "^Current Map of Red Tide Counts",
                    "^Statewide Red Tide Status Map", "^Red Tide Status Map", "^View a larger map", "^RED TIDE STATUS REPORTS",
                    "^MAP OF RED TIDE COUNTS", "^RELATED LINKS", "^To see detailed information", "^Statewide Google Earth Map",
                    "^Key for Results", "^This information, including maps", "^QUESTIONS\\?", "^Questions\\?", "^Other Harmful Algal Bloom Species",
                    "^Hotlines and Information Sources", "^Additional Information$", "^Blue-Green Algae", "^Latest Red Tide Status",
                    "^The next (complete )?status report", "^Archived status maps", "^For additional information about red tide",
                    "^To learn more about various organisms", "^The FWRI HAB group", "^Call 866", "^FWRI recently commissioned", "^top of page$")

#' Heading-only lines inside a section (they would otherwise join the next sentence).
HEADING_LINES <- "^(Current Conditions|Fish Kills|Respiratory Irritation|Forecast|Additional details follow\\.?|Additional Information|Statewide Information|Regional Red Tide Summaries.*|East Region:?|Northwest Region:?|Southwest Region:?)$"

#' Sentences that forecast or speculate rather than report (not read for impacts or categories).
SPECULATIVE <- "\\b(forecasts?|predicts?|predicted|are possible|is possible|may (be|occur|cause)|could cause|potential|expected|next [0-9.]+ days|movement of (surface|subsurface|bottom))\\b"

#' Split a page's text into its dated report sections.
#' Three page forms have no report heading of their own and are covered by fallbacks: the 2020-2021
#' page dated only by its map caption ("Red Tide Status Map (January 27, 2021)") with the body under
#' "Current Conditions"; the 2001 page with undated "Northwest status-No event." lines, dated by the
#' capture (flag date_from_capture_bound); the 2002-2003 "RED TIDE STATUS AS OF" heading, a regional format.
#' @param capture_date the capture's date (the fallback date of an undated page), or NA.
#' @return a list of list(format, date, heading, lines, flags) in page order; empty when nothing dates the page.
split_report_sections <- function(text, year_hint = NA, month_hint = NA, capture_date = NA) {
  h <- find_report_headings(text, year_hint, month_hint)
  lines_all <- strsplit(text, "\n", fixed = TRUE)[[1]]
  if (!nrow(h)) {
    # the map-dated page with a "Current Conditions" body
    mp <- regexpr(REPORT_DATE_PATTERNS[["map"]], text, ignore.case = TRUE, perl = TRUE)
    cc <- grep("^Current Conditions", lines_all)
    if (mp > 0 && length(cc)) {
      d <- parse_date_any(sub("^[^(]*\\(", "", regmatches(text, mp)))
      line_start <- cumsum(c(1L, nchar(lines_all, type = "chars")[-length(lines_all)] + 1L))
      map_line <- findInterval(as.integer(mp), line_start)
      if (!is.na(d) && map_line > cc[1]) {
        body <- lines_all[(cc[1] + 1L):(map_line - 1L)]
        body <- body[nzchar(trimws(body))]
        if (length(body)) return(list(list(format = "current", date = d, heading = trimws(regmatches(text, mp)), lines = body, flags = "date_from_map_caption")))
      }
    }
    # the undated 2001 page: region status lines, dated by the capture
    st <- grep("^(Northwest|Southwest|East) (status|region)\\s*[-:]", lines_all, ignore.case = TRUE)
    if (length(st) && !is.na(capture_date)) {
      body <- lines_all[st[1]:min(length(lines_all), st[length(st)] + 1L)]
      return(list(list(format = "regional", date = as.Date(capture_date), heading = "Red Tide Current Status (undated page; the capture's date)", lines = body[nzchar(trimws(body))], flags = "date_from_capture_bound")))
    }
    return(list())
  }
  key <- paste(h$format, h$date)
  h <- h[!duplicated(key, fromLast = TRUE), , drop = FALSE]     # a table of contents repeats the headings above the sections: keep the last
  h <- h[order(h$start), , drop = FALSE]
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  line_start <- cumsum(c(1L, nchar(lines, type = "chars")[-length(lines)] + 1L))
  h$line <- findInterval(h$start, line_start)
  out <- vector("list", nrow(h))
  for (i in seq_len(nrow(h))) {
    from <- h$line[i] + 1L
    to <- if (i < nrow(h)) h$line[i + 1] - 1L else length(lines)
    body <- if (from <= to) lines[from:to] else character(0)
    body <- body[nzchar(trimws(body))]
    if (length(body)) {
      foot <- which(Reduce(`|`, lapply(FOOTER_MARKERS, function(p) grepl(p, body, ignore.case = TRUE))))
      if (length(foot)) body <- body[seq_len(min(foot) - 1L)]
    }
    out[[i]] <- list(format = if (h$format[i] == "asof") "regional" else h$format[i], date = h$date[i], heading = trimws(h$heading[i]), lines = body, flags = character(0))
  }
  out[vapply(out, function(s) length(s$lines) > 0, logical(1))]
}

#' The region a sentence speaks of, from its phrases; NA when none.
region_of_phrase <- function(s) {
  s <- tolower(s)
  if (grepl("southwest (florida|coast|region)|sw florida", s)) return("sw")
  if (grepl("northwest (florida|coast|region)|panhandle|nw florida|big bend", s)) return("nw")
  if (grepl("east (coast|region)|northeast florida|southeast florida|atlantic|indian river lagoon", s)) return("ec")
  NA_character_
}

#' The place qualifier that precedes a county mention: offshore, alongshore, inshore, or NA.
qualifier_before <- function(sentence, pos) {
  seg <- tolower(substr(sentence, max(1, pos - 60), pos))
  if (grepl("offshore", seg)) return("offshore")
  if (grepl("alongshore|along the", seg)) return("alongshore")
  if (grepl("inshore|inside|in the .*(bay|lagoon|river|harbor|sound)", seg)) return("inshore")
  NA_character_
}

#' A sample count in a stretch of text: "in nine samples", "18 samples", "one out of eight samples", "a sample".
count_in <- function(seg) {
  m <- regmatches(seg, regexec("\\b([A-Za-z-]+|[0-9,]+) (out of ([0-9]+|[a-z]+) )?(water |total )?samples?\\b", seg, ignore.case = TRUE))[[1]]
  if (!length(m)) return(NA_integer_)
  n <- parse_count(m[2])
  if (is.na(n) && tolower(m[2]) %in% c("several", "numerous", "additional", "many", "multiple", "the", "water", "in")) return(NA_integer_)
  n
}

VERB_AFTER <- "\\b(contain(ed|s|ing)?|had|has|have|with|were|was|is|are|detected|showed|revealed)\\b"
NEGATED <- "\\bnot (detected|observed|present|found)\\b|did not contain|contained no\\b|no (karenia|k\\. brevis)|was absent|were absent"

#' The county concentration clauses of one sentence (see the file header for the rule).
#' @return data frame county, cat_min, cat_max, n_samples, qualifier (zero rows when the sentence has no clause).
county_clauses <- function(sentence) {
  empty <- data.frame(county = character(0), cat_min = character(0), cat_max = character(0), n_samples = integer(0), qualifier = character(0), stringsAsFactors = FALSE)
  if (grepl("fish kill|respiratory|dead fish|bloom concentrations|bloom levels", sentence, ignore.case = TRUE) || grepl(SPECULATIVE, sentence, ignore.case = TRUE)) return(empty)
  cm <- county_matches(sentence)
  if (!nrow(cm)) return(empty)
  cats <- find_categories(sentence)
  tok <- rbind(
    if (nrow(cats)) data.frame(pos = cats$start, end = cats$end, type = "cat", val = cats$cat, stringsAsFactors = FALSE),
    data.frame(pos = cm$start, end = cm$end, type = "county", val = cm$county, stringsAsFactors = FALSE))
  tok <- tok[order(tok$pos), ]
  # county groups: runs of counties with no category between them
  g <- integer(nrow(tok)); gid <- 0L; prev <- "cat"
  for (i in seq_len(nrow(tok))) { if (tok$type[i] == "county") { if (prev != "county") gid <- gid + 1L; g[i] <- gid }; prev <- tok$type[i] }
  tok$group <- g
  n_groups <- gid
  owned <- vector("list", n_groups)
  # category runs and their owners
  i <- 1L
  while (i <= nrow(tok)) {
    if (tok$type[i] != "cat") { i <- i + 1L; next }
    j <- i; while (j < nrow(tok) && tok$type[j + 1] == "cat") j <- j + 1L
    run <- tok$val[i:j]
    before_idx <- if (i > 1) max(which(tok$type[seq_len(i - 1)] == "county")) else NA
    after_idx <- if (j < nrow(tok)) j + min(which(tok$type[(j + 1):nrow(tok)] == "county")) else NA
    A <- if (!is.na(before_idx)) tok$group[before_idx] else 0L
    B <- if (!is.na(after_idx)) tok$group[after_idx] else 0L
    joined_to_A <- A > 0 && grepl(VERB_AFTER, substr(sentence, tok$end[before_idx] + 1L, tok$pos[i] - 1L), ignore.case = TRUE)
    owner <- if (joined_to_A) A else if (B > 0) B else A
    if (owner > 0) owned[[owner]] <- c(owned[[owner]], run)
    i <- j + 1L
  }
  negated <- grepl(NEGATED, sentence, ignore.case = TRUE)
  rows <- list()
  for (k in seq_len(n_groups)) {
    members <- tok[tok$group == k, ]
    cats_k <- owned[[k]]
    if (!length(cats_k)) {
      if (!negated) next
      cats_k <- "not_detected"
    }
    cats_k <- cats_k[cats_k %in% CATEGORIES]
    if (!length(cats_k)) next
    # the sample count: in parentheses right after the county ("Pinellas County (in 15 samples)", 2021), else
    # between the previous group and this one ("in 18 samples collected from Pinellas County")
    first <- members$pos[1]
    prev_end <- if (k > 1) max(tok$end[tok$group == k - 1]) else 0L
    after <- substr(sentence, max(members$end) + 1L, max(members$end) + 40L)
    pm <- regmatches(after, regexec("^\\s*(County|counties)?\\s*\\((in )?([A-Za-z-]+|[0-9,]+) (total )?samples?\\)", after, ignore.case = TRUE))[[1]]
    n <- if (length(pm)) parse_count(pm[4]) else count_in(substr(sentence, prev_end + 1L, first - 1L))
    for (cty in members$val)
      rows[[length(rows) + 1]] <- data.frame(county = cty, cat_min = CATEGORIES[min(CATEGORY_RANK[cats_k])], cat_max = CATEGORIES[max(CATEGORY_RANK[cats_k])],
                                             n_samples = n, qualifier = qualifier_before(sentence, first), stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(empty)
  do.call(rbind, rows)
}

#' yes / no / not_stated for an impact named in a set of sentences, with the counties named.
impact_of <- function(sentences, pattern) {
  hits <- sentences[grepl(pattern, sentences, ignore.case = TRUE)]
  hits <- hits[!grepl(SPECULATIVE, hits, ignore.case = TRUE)]
  if (!length(hits)) return(list(value = "not_stated", counties = character(0), sentence = NA_character_))
  neg <- grepl("\\bno (reports? of|new reports? of|additional)?\\s*(fish kills?|respiratory|dead fish)|\\bnot (been )?(reported|received)|were not reported|was not reported|have not been received|^none\\b|: none\\b", hits, ignore.case = TRUE)
  if (any(!neg)) {
    yes <- hits[!neg]
    cts <- unique(unlist(lapply(yes, find_counties)))
    return(list(value = "yes", counties = cts, sentence = yes[1]))
  }
  list(value = "no", counties = character(0), sentence = hits[1])
}

#' The bloom statement of a set of sentences: yes / no / not_stated and the sentence.
bloom_statement_of <- function(sentences) {
  if (any(grepl("^No event\\b", sentences)) && !any(grepl("\\bbloom", sentences, ignore.case = TRUE))) return(list(value = "no", sentence = sentences[grepl("^No event\\b", sentences)][1]))
  s <- sentences[grepl("\\bbloom", sentences, ignore.case = TRUE) & !grepl(SPECULATIVE, sentences, ignore.case = TRUE)]
  if (!length(s)) return(list(value = "not_stated", sentence = NA_character_))
  no <- grepl("\\bno( [a-z]+){0,4} bloom|not at bloom|bloom (concentrations?|levels?)[^.]*(were|was|have been|has been) not (observed|present|detected)|bloom[^.]*(has|have) (ended|dissipated|subsided)|not (a |at )?bloom", s, ignore.case = TRUE)
  yes <- grepl("bloom[^.]*(persists?|continues?|is present|was present|remains?|ongoing|was observed|were observed|were present|was detected|has been identified|patch)|^A bloom|bloom of (the )?(florida )?red tide|bloom (concentrations?|levels?)[^.]*(were|was|have been|has been) (observed|present|detected|found)", s, ignore.case = TRUE) & !no
  if (any(yes)) return(list(value = "yes", sentence = s[yes][1]))
  if (any(no)) return(list(value = "no", sentence = s[no][1]))
  list(value = "not_stated", sentence = NA_character_)
}

#' The bloom sentence of the current format: "Bloom concentrations (>100,000 cells/liter) were present in six samples from Gulf County".
BLOOM_PHRASE <- "bloom (concentrations?|levels?)[^.]*(were|was|have been|has been) (observed|present|detected|found) in"

#' Counties named in the bloom sentence: FWC's bloom criterion is medium or high, so these counties
#' are at least medium. The sentence restates counties the region paragraphs already carry with
#' their ranges; parse_fwc_section() adds a row only for a county named nowhere else (as medium, with
#' the qualifier bloom_statement and the flag bloom_phrase_as_medium).
bloom_phrase_counties <- function(sentences) {
  s <- sentences[grepl(BLOOM_PHRASE, sentences, ignore.case = TRUE)]
  unique(unlist(lapply(s, find_counties)))
}

#' Parse one dated section of an FWC report.
#' @param section list(format, date, heading, lines) from split_report_sections(); for a bulletin, the whole text as one section.
#' @param page_text the whole page's text (the sampling period may be stated outside the section).
#' @return list(report = one-row data frame, counties = data frame of county clauses, flags = character)
parse_fwc_section <- function(section, page_text = NULL) {
  lines <- section$lines
  lines <- lines[!grepl(HEADING_LINES, trimws(lines), ignore.case = TRUE) | grepl("Region:", lines)]
  flags <- if (is.null(section$flags)) character(0) else section$flags
  fmt <- section$format
  # region blocks
  blocks <- list()
  if (fmt %in% c("regional", "regional2")) {
    idx <- grep("^(East|Northwest|Southwest|Northeast|Southeast)( Coast| Region| status)?\\s*[-:]", lines, ignore.case = TRUE)
    for (k in seq_along(idx)) {
      reg <- tolower(sub("\\s*[-:].*$", "", sub("( Coast| Region| status)", "", lines[idx[k]], ignore.case = TRUE)))
      reg <- c(east = "ec", northeast = "ec", southeast = "ec", northwest = "nw", southwest = "sw")[[reg]]
      to <- if (k < length(idx)) idx[k + 1] - 1L else length(lines)
      body <- c(sub("^[^-:]*[-:]\\s*", "", lines[idx[k]]), if (to > idx[k]) lines[(idx[k] + 1L):to])
      body <- body[!grepl("coast (current status report|regional map)|^(East|Northwest|Southwest) coast (report|map)", body, ignore.case = TRUE)]
      blocks[[reg]] <- paste(c(blocks[[reg]], body), collapse = " ")
    }
    if (!length(idx)) blocks[["all"]] <- paste(lines, collapse = " ")
  } else if (fmt == "current") {
    reg_idx <- grep("^(In (Southwest|Northwest|Northeast|Southeast) Florida|Along the Florida East Coast|Along the (Florida )?East Coast|In the Florida Keys)", lines)
    for (k in reg_idx) {
      reg <- region_of_phrase(lines[k]); if (is.na(reg)) reg <- "sw"
      blocks[[reg]] <- paste(c(blocks[[reg]], lines[k]), collapse = " ")
    }
    rest <- setdiff(seq_along(lines), reg_idx)
    rest <- rest[!grepl("^the (Southwest|Northwest|Florida East|East) (Florida )?Coast report and map", lines[rest])]
    blocks[["all"]] <- paste(lines[rest], collapse = " ")
  } else {
    blocks[["all"]] <- paste(lines, collapse = " ")
  }
  blocks <- blocks[nzchar(trimws(unlist(blocks)))]
  if (!length(blocks)) return(NULL)   # a section of headings and links only: no report
  all_sentences <- unlist(lapply(blocks, split_sentences), use.names = FALSE)
  # county clauses, per block
  county_rows <- list()
  for (reg in names(blocks)) {
    for (s in split_sentences(blocks[[reg]])) {
      cl <- county_clauses(s)
      if (nrow(cl)) {
        cl$region <- if (reg == "all") county_region(cl$county) else reg
        cl$verbatim <- s
        county_rows[[length(county_rows) + 1]] <- cl
      }
    }
  }
  counties <- if (length(county_rows)) do.call(rbind, county_rows) else data.frame(county = character(0), cat_min = character(0), cat_max = character(0), n_samples = integer(0), qualifier = character(0), region = character(0), verbatim = character(0), stringsAsFactors = FALSE)
  # the bloom sentence: a county it names that has a clause row keeps that row (the clause carries the
  # range); a county named only there gets one row as medium, the floor FWC's criterion sets
  bps <- all_sentences[grepl(BLOOM_PHRASE, all_sentences, ignore.case = TRUE)]
  bpc <- unique(unlist(lapply(bps, find_counties)))
  bp_only <- setdiff(bpc, counties$county)
  if (length(bp_only)) {
    flags <- c(flags, "bloom_phrase_as_medium")
    verb <- vapply(bp_only, function(cty) bps[vapply(bps, function(x) cty %in% find_counties(x), logical(1))][1], character(1), USE.NAMES = FALSE)
    counties <- rbind(counties, data.frame(county = bp_only, cat_min = "medium", cat_max = "medium", n_samples = NA_integer_, qualifier = "bloom_statement",
                                           region = county_region(bp_only), verbatim = verb, stringsAsFactors = FALSE))
  }
  # regions whose block says the organism was not found and names no county clause
  regions_none <- character(0)
  for (reg in intersect(names(blocks), c("sw", "nw", "ec"))) {
    if (!any(counties$region %in% reg) && any(grepl(NEGATED, split_sentences(blocks[[reg]]), ignore.case = TRUE))) regions_none <- c(regions_none, reg)
  }
  # categories named with no county to carry them (offshore patches: "medium to high concentrations were detected 1 to 6 miles offshore")
  loose <- character(0)
  for (s in all_sentences) {
    if (grepl("fish kill|respiratory|dead fish|bloom concentrations|bloom levels", s, ignore.case = TRUE) || grepl(SPECULATIVE, s, ignore.case = TRUE)) next
    cats <- find_categories(s)
    if (nrow(cats) && !length(find_counties(s)) && grepl("concentration|cells", s, ignore.case = TRUE)) loose <- c(loose, cats$cat)
  }
  if (length(loose)) flags <- c(flags, "category_without_county")
  mx <- max_category(c(counties$cat_max, loose, if (length(bpc)) "medium"))   # the bloom sentence sets a floor of medium
  statewide_none <- any(grepl("(not observed|not detected) in (any )?(water )?samples collected (statewide|throughout florida|in florida)|was not (observed|detected) (statewide|anywhere|in florida)", all_sentences, ignore.case = TRUE))
  if (is.na(mx) && (statewide_none || any(grepl(NEGATED, all_sentences, ignore.case = TRUE)))) mx <- "not_detected"
  bloom <- bloom_statement_of(all_sentences)
  fk <- impact_of(all_sentences, "fish kills?|dead fish|fish mortalit")
  ri <- impact_of(all_sentences, "respiratory irritation")
  # the key sentence: the bloom statement, else the first sentence that names the organism, else the first sentence
  key <- bloom$sentence
  if (is.na(key)) {
    first_block <- if (!is.null(blocks[["sw"]])) blocks[["sw"]] else blocks[[1]]
    fs <- split_sentences(first_block)
    named <- fs[grepl("brevis|red tide", fs, ignore.case = TRUE)]
    key <- if (length(named)) named[1] else if (length(fs)) fs[1] else NA_character_
  }
  # the sampling period
  period <- list(start = NA, end = NA, derived = "no")
  src <- paste(c(lines, if (!is.null(page_text)) page_text), collapse = "\n")
  m <- regmatches(src, regexec(paste0("MAP OF RED TIDE COUNTS \\(", MONTHS_RE, "\\.? ([0-9]{1,2})\\s*[-–—]+\\s*(", MONTHS_RE, "\\.? )?([0-9]{1,2}),? ([0-9]{4})\\)"), src, ignore.case = TRUE))[[1]]
  if (length(m) == 7) {
    m1 <- m[2]; d1 <- m[3]; m2 <- if (nzchar(m[5])) m[5] else m1; d2 <- m[6]; y <- m[7]
    period$start <- parse_date_any(paste(m1, d1, y)); period$end <- parse_date_any(paste(m2, d2, y))
    if (!is.na(period$start) && !is.na(period$end) && period$start > period$end) period$start <- seq(period$start, by = "-1 year", length.out = 2)[2]
  } else if (grepl("over the past week|this week|past week", src, ignore.case = TRUE)) {
    period$start <- section$date - 7; period$end <- section$date; period$derived <- "yes"; flags <- c(flags, "period_derived")
  }
  regions <- sort(unique(c(names(blocks)[names(blocks) %in% c("sw", "nw", "ec")], counties$region[!is.na(counties$region)])))
  if (!length(regions) && statewide_none) regions <- c("ec", "nw", "sw")
  if (!length(regions)) flags <- c(flags, "no_region")
  detected <- unique(counties$county[counties$cat_max != "not_detected"])
  bloom_counties <- unique(counties$county[counties$cat_max %in% c("medium", "high")])
  cc_str <- if (nrow(counties)) paste(sprintf("%s:%s-%s:%s", counties$county, counties$cat_min, counties$cat_max, ifelse(is.na(counties$n_samples), "", counties$n_samples)), collapse = ";") else NA_character_
  quality <- if (!is.na(mx) && !is.na(key) && length(regions)) "full" else if (!is.na(key)) "partial" else "text_only"
  report <- data.frame(
    report_date = format(section$date), title = section$heading, era = fmt, regions = paste(regions, collapse = ";"), regions_none = paste(regions_none, collapse = ";"),
    period_start = if (is.na(period$start)) NA_character_ else format(period$start), period_end = if (is.na(period$end)) NA_character_ else format(period$end),
    period_derived = period$derived, bloom_statement = bloom$value, bloom_reported = if (is.na(mx)) NA_character_ else if (mx %in% c("medium", "high")) "yes" else "no",
    max_category = mx, county_categories = cc_str, counties_detected = paste(detected, collapse = ";"), counties_bloom = paste(bloom_counties, collapse = ";"),
    fish_kills = fk$value, fish_kill_counties = paste(fk$counties, collapse = ";"), respiratory = ri$value, respiratory_counties = paste(ri$counties, collapse = ";"),
    key_sentence = key, parser = "parse_fwc_section", parser_version = PARSER_VERSION_FWC, parse_quality = quality,
    parse_flags = paste(flags, collapse = ";"), stringsAsFactors = FALSE)
  list(report = report, counties = counties, flags = flags)
}
