# Vocabularies and helpers every parser shares: FWC's concentration categories, Florida's coastal
# counties by FWC reporting region, number words, dates in the forms the reports use, sentence
# splitting, and the heading patterns that date a report.

#' FWC's concentration categories in order (the key printed on the status page): background at or
#' below 1,000 cells/L; very low above 1,000 to 10,000; low above 10,000 to 100,000; medium above
#' 100,000 to 1,000,000; high above 1,000,000. not_detected sits below background.
CATEGORIES <- c("not_detected", "background", "very_low", "low", "medium", "high")
CATEGORY_RANK <- setNames(seq_along(CATEGORIES), CATEGORIES)

#' The phrases that name a category in the text (longest first, so "very low" wins over "low"),
#' NOAA's split classes folded into FWC's.
CATEGORY_PHRASES <- c(
  "very low a" = "very_low", "very low b" = "very_low", "very low" = "very_low",
  "low a" = "low", "low b" = "low", "background" = "background", "medium" = "medium", "high" = "high", "low" = "low",
  "not present" = "not_detected", "not detected" = "not_detected", "not observed" = "not_detected")

#' Florida's coastal counties with the region FWC reports them under: Northwest Florida (nw) from
#' Escambia to Pasco, Southwest Florida (sw) from Pinellas to Monroe, the East Coast (ec) from
#' Nassau to Miami-Dade. Monroe is reported under Southwest Florida.
FL_COUNTIES <- data.frame(
  county = c("Escambia", "Santa Rosa", "Okaloosa", "Walton", "Bay", "Gulf", "Franklin", "Wakulla", "Jefferson", "Taylor",
             "Dixie", "Levy", "Citrus", "Hernando", "Pasco",
             "Pinellas", "Hillsborough", "Manatee", "Sarasota", "Charlotte", "Lee", "Collier", "Monroe",
             "Nassau", "Duval", "St. Johns", "Flagler", "Volusia", "Brevard", "Indian River", "St. Lucie", "Martin",
             "Palm Beach", "Broward", "Miami-Dade"),
  region = c(rep("nw", 15), rep("sw", 8), rep("ec", 12)),
  stringsAsFactors = FALSE)

#' A regular expression that matches any county name (longest names first; "St." spelled with or
#' without the period, "Miami-Dade" with a hyphen or a space).
COUNTY_REGEX <- local({
  alt <- FL_COUNTIES$county
  alt <- gsub("St\\. ", "St\\\\.? ", alt)
  alt <- gsub("Miami-Dade", "Miami[- ]Dade", alt, fixed = TRUE)
  alt <- alt[order(-nchar(alt))]
  paste0("\\b(", paste(alt, collapse = "|"), ")\\b")
})

#' Normalize a matched county spelling to the table's.
norm_county <- function(x) {
  x <- gsub("\\bSt ", "St. ", x)
  x <- gsub("Miami Dade", "Miami-Dade", x, fixed = TRUE)
  x
}

#' The region of a county, NA when unknown.
county_region <- function(county) FL_COUNTIES$region[match(county, FL_COUNTIES$county)]

#' The county-name matches of a string that are the county and not another place carrying the name:
#' "Gulf" in Gulf Coast, Gulf of Mexico, Gulf Breeze or "the (eastern) Gulf"; "Bay" after another
#' capitalized word or "the" (Tampa Bay, Sarasota Bay, St. Joseph Bay, East Bay, the bay); "Indian
#' River" in Indian River Lagoon or "the Indian River" (the river, "in the Indian River (Brevard
#' County)"); "Walton" in Fort Walton Beach; "manatee" the animal, in lower case.
#' Every exclusion is lifted when "County" or "counties" follows the name, and a comma before "Bay"
#' or "Gulf" keeps a list ("Walton, Bay, Gulf, and Franklin counties") whole. The parsers and the
#' second extraction all read counties through this one function (positions and names together).
#' @return data frame start, end, county (the table's spelling), in order of appearance; zero rows when none.
county_matches <- function(s) {
  empty <- data.frame(start = integer(0), end = integer(0), county = character(0), stringsAsFactors = FALSE)
  pos <- gregexpr(COUNTY_REGEX, s, ignore.case = TRUE)[[1]]
  if (pos[1] < 0) return(empty)
  start <- as.integer(pos); end <- start + attr(pos, "match.length") - 1L
  word <- substring(s, start, end)
  # title case the match to the table's spelling (the text may say "pinellas county" in lower case)
  county <- norm_county(vapply(word, function(w) FL_COUNTIES$county[match(tolower(norm_county(w)), tolower(FL_COUNTIES$county))], character(1), USE.NAMES = FALSE))
  before <- substring(s, pmax(1L, start - 40L), start - 1L)
  after <- substring(s, end + 1L, end + 40L)
  county_follows <- grepl("^\\s+count(y|ies)\\b", after, ignore.case = TRUE)
  excluded <- !county_follows & (
    (county == "Gulf" & (grepl("^\\s+(coast|of mexico|waters|side|stream|shores?|beaches|breeze|islands|state)\\b", after, ignore.case = TRUE) |
                         grepl("\\bthe\\s+([a-z]+\\s+)?$", before, ignore.case = TRUE))) |
    (county == "Bay" & grepl("(\\b[A-Z][A-Za-z.]*|\\bthe)\\s+$", before)) |
    (county == "Indian River" & (grepl("^\\s+lagoon\\b", after, ignore.case = TRUE) | grepl("\\bthe\\s+$", before, ignore.case = TRUE))) |
    (county == "Walton" & grepl("\\bFort\\s+$", before, ignore.case = TRUE)) |
    (county == "Manatee" & word == "manatee"))
  out <- data.frame(start = start, end = end, county = county, stringsAsFactors = FALSE)[!excluded, , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' All county names found in a string, in order of appearance, normalized, duplicates kept.
find_counties <- function(s) county_matches(s)$county

#' Number words the reports use for sample counts ("in nine samples", "in a sample", "twenty-two samples").
NUMBER_WORDS <- c(a = 1, an = 1, one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7, eight = 8, nine = 9, ten = 10,
                  eleven = 11, twelve = 12, thirteen = 13, fourteen = 14, fifteen = 15, sixteen = 16, seventeen = 17, eighteen = 18,
                  nineteen = 19, twenty = 20, thirty = 30, forty = 40, fifty = 50, sixty = 60, seventy = 70, eighty = 80, ninety = 90)

#' A count from a number word, a hyphenated pair ("twenty-two"), or digits; NA when unknown.
parse_count <- function(w) {
  w <- tolower(trimws(w))
  if (grepl("^[0-9,]+$", w)) return(as.integer(gsub(",", "", w)))
  if (w %in% names(NUMBER_WORDS)) return(as.integer(NUMBER_WORDS[[w]]))
  parts <- strsplit(w, "[- ]")[[1]]
  if (length(parts) == 2 && all(parts %in% names(NUMBER_WORDS))) return(as.integer(sum(NUMBER_WORDS[parts])))
  NA_integer_
}

MONTHS_RE <- "(January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)"

#' A date from the forms the reports use: "August 4, 2006", "Aug. 4, 2006", "4 January 2010",
#' "1.20.17", "01/20/2017", "2017-01-20". The first date found in the string; NA when none.
parse_date_any <- function(s) {
  if (is.na(s) || !nzchar(s)) return(as.Date(NA))
  pats <- list(
    list(re = paste0(MONTHS_RE, "\\.? +([0-9]{1,2})(st|nd|rd|th)?,? +([0-9]{4})"), f = function(m) as.Date(paste(m[2], m[3], m[5]), "%b %d %Y")),
    list(re = paste0("([0-9]{1,2}) +", MONTHS_RE, "\\.?,? +([0-9]{4})"), f = function(m) as.Date(paste(m[3], m[2], m[4]), "%b %d %Y")),
    list(re = "\\b([0-9]{4})-([0-9]{2})-([0-9]{2})\\b", f = function(m) as.Date(paste(m[2], m[3], m[4], sep = "-"))),
    list(re = "\\b([0-9]{1,2})[./-]([0-9]{1,2})[./-]([0-9]{4}|[0-9]{2})\\b", f = function(m) {
      y <- as.integer(m[4]); if (y < 100) y <- y + 2000
      as.Date(sprintf("%04d-%02d-%02d", y, as.integer(m[2]), as.integer(m[3])))
    }))
  for (p in pats) {
    m <- regmatches(s, regexec(p$re, s, ignore.case = TRUE))[[1]]
    if (length(m)) {
      d <- tryCatch(p$f(m), error = function(e) as.Date(NA))
      if (!is.na(d)) return(d)
    }
  }
  as.Date(NA)
}

#' Split a paragraph into sentences at ". ", "! " and "? " (not after "St." or a single initial).
split_sentences <- function(s) {
  s <- gsub("\\s+", " ", s)
  s <- gsub("\\b(St|Dr|Mr|Ms|Mrs|vs|approx|ft|Fig|No)\\.", "\\1<DOT>", s)
  s <- gsub("\\b(K)\\. (brevis)", "\\1<DOT> \\2", s)
  parts <- strsplit(s, "(?<=[.!?])\\s+(?=[A-Z0-9\u201c\"(])", perl = TRUE)[[1]]
  trimws(gsub("<DOT>", ".", parts, fixed = TRUE))
}

#' The heading patterns that date a report, tried in order; each returns the date string it captured.
#' The headings, by format, that open a dated report inside a page: "current" (2019 onward),
#' "status" (about 2015-2018: "Red Tide Status (April 8, 2016)"), "summary" (about 2013-2015: "Red
#' Tide Summary (August 8, 2014)"), "regional" (2001 to about 2013: "REGIONAL RED TIDE SUMMARIES
#' (August 4, 2006)" with "East Region:", "Northwest Region:", "Southwest Region:" paragraphs),
#' "midweek" (a midweek update that may share a page with the Friday report), and the GovDelivery
#' titles with a numeric date. A page can hold more than one dated section.
DATE_IN_PARENS <- paste0("\\(\\s*(", MONTHS_RE, "\\.? +[0-9]{1,2},? +[0-9]{4})\\s*\\)")
REPORT_DATE_PATTERNS <- c(
  current  = paste0("Red Tide Status Update for +(", MONTHS_RE, "\\.? +[0-9]{1,2},? +[0-9]{4})"),
  midweek  = paste0("Mid-?week (Red Tide )?Update[^(\n]{0,20}", DATE_IN_PARENS),
  status   = paste0("Red Tide Status( Update| Report)?\\s*", DATE_IN_PARENS),
  summary  = paste0("Red Tide Summary\\s*", DATE_IN_PARENS),
  regional = paste0("Regional Red Tide Summar(y|ies)[^(\n]{0,20}", DATE_IN_PARENS),
  regional2 = paste0("Regional Red Tide Summar(y|ies) for +(", MONTHS_RE, "\\.? +[0-9]{1,2},? +[0-9]{4})"),
  asof     = paste0("Red Tide Status as of:?\\s+([0-9]{1,2}/[0-9]{1,2}/[0-9]{2,4}|", MONTHS_RE, "\\.? +[0-9]{1,2},? +[0-9]{4})"),
  report   = paste0("Red Tide Report\\s*", DATE_IN_PARENS),
  numeric  = "Red Tide (Status )?(Update|Report)[^\n]{0,20}?\\b([0-9]{1,2}[./-][0-9]{1,2}[./-][0-9]{2,4})\\b",
  map      = paste0("(Statewide Red Tide Status Map|Red Tide Status Map)[^(\n]{0,20}", DATE_IN_PARENS))

#' The same headings with the year left out ("REGIONAL RED TIDE SUMMARIES (August 4)"): the old
#' pages print the full date in their table of contents and the month and day over the section.
DATE_NO_YEAR <- paste0("\\(\\s*(", MONTHS_RE, "\\.? +[0-9]{1,2})\\s*\\)")
REPORT_DATE_PATTERNS_NO_YEAR <- c(
  midweek  = paste0("Mid-?week (Red Tide )?Update[^(\n]{0,20}", DATE_NO_YEAR),
  status   = paste0("Red Tide Status( Update| Report)?\\s*", DATE_NO_YEAR),
  summary  = paste0("Red Tide Summary\\s*", DATE_NO_YEAR),
  regional = paste0("Regional Red Tide Summar(y|ies)[^(\n]{0,20}", DATE_NO_YEAR))

#' Every dated report heading in a page's text, in order of position: the format, the date and
#' the character position where its section starts. A heading without a year takes the year of a
#' full-dated heading of the same format and month-day in the page, else the year hint (the
#' capture's year; a December heading seen in January belongs to the year before).
find_report_headings <- function(text, year_hint = NA, month_hint = NA) {
  out <- list()
  for (nm in setdiff(names(REPORT_DATE_PATTERNS), c("map", "numeric"))) {
    re <- REPORT_DATE_PATTERNS[[nm]]
    pos <- gregexpr(re, text, ignore.case = TRUE, perl = TRUE)[[1]]
    if (pos[1] < 0) next
    m <- regmatches(text, list(pos))[[1]]
    for (i in seq_along(m)) {
      d <- parse_date_any(sub("^[^(]*\\(", "", m[i]))
      if (is.na(d)) d <- parse_date_any(m[i])
      if (!is.na(d)) out[[length(out) + 1]] <- data.frame(format = nm, date = d, start = as.integer(pos[i]), heading = m[i], stringsAsFactors = FALSE)
    }
  }
  full <- if (length(out)) do.call(rbind, out) else NULL
  for (nm in names(REPORT_DATE_PATTERNS_NO_YEAR)) {
    re <- REPORT_DATE_PATTERNS_NO_YEAR[[nm]]
    pos <- gregexpr(re, text, ignore.case = TRUE, perl = TRUE)[[1]]
    if (pos[1] < 0) next
    m <- regmatches(text, list(pos))[[1]]
    for (i in seq_along(m)) {
      md <- sub("^.*\\(\\s*", "", sub("\\s*\\)\\s*$", "", m[i]))
      md_2000 <- parse_date_any(paste(md, "2000"))
      cand <- if (!is.null(full) && !is.na(md_2000)) full[full$format == nm & format(full$date, "%m-%d") == format(md_2000, "%m-%d"), ] else NULL
      y <- if (!is.null(cand) && nrow(cand)) as.integer(format(cand$date[1], "%Y")) else {
        if (is.na(year_hint)) next
        mon <- match(tolower(sub(" .*$", "", md)), tolower(month.name))
        if (is.na(mon)) mon <- match(tolower(substr(sub(" .*$", "", md), 1, 3)), tolower(month.abb))
        as.integer(year_hint) - as.integer(!is.na(mon) && mon == 12 && !is.na(month_hint) && month_hint == 1)
      }
      d <- parse_date_any(paste(md, y))
      if (!is.na(d)) out[[length(out) + 1]] <- data.frame(format = nm, date = d, start = as.integer(pos[i]), heading = m[i], stringsAsFactors = FALSE)
    }
  }
  if (!length(out)) return(data.frame(format = character(0), date = as.Date(character(0)), start = integer(0), heading = character(0)))
  h <- do.call(rbind, out)
  h <- h[order(h$start), ]
  h <- h[!duplicated(h$start), ]
  rownames(h) <- NULL
  h
}

#' The date a report's text carries, from the first heading pattern that matches.
#' @return list(date, pattern, matched) with NA date when none matches.
find_report_date <- function(text) {
  for (nm in names(REPORT_DATE_PATTERNS)) {
    re <- REPORT_DATE_PATTERNS[[nm]]
    m <- regmatches(text, regexpr(re, text, ignore.case = TRUE, perl = TRUE))
    if (length(m)) {
      d <- parse_date_any(sub("^.*?(\\(|for +|Update +|Report +)", "", m, ignore.case = TRUE, perl = TRUE))
      if (is.na(d)) d <- parse_date_any(m)
      if (!is.na(d)) return(list(date = d, pattern = nm, matched = m))
    }
  }
  list(date = as.Date(NA), pattern = NA_character_, matched = NA_character_)
}

#' Category phrases found in a string, in order, as category ids (longest phrase wins at each spot).
find_categories <- function(s) {
  s <- tolower(s)
  hits <- list()
  for (ph in names(CATEGORY_PHRASES)) {
    pos <- gregexpr(paste0("\\b", ph, "\\b"), s, perl = TRUE)[[1]]
    if (pos[1] > 0) hits[[ph]] <- data.frame(start = as.integer(pos), end = as.integer(pos) + attr(pos, "match.length") - 1L, cat = CATEGORY_PHRASES[[ph]], phrase = ph, stringsAsFactors = FALSE)
  }
  if (!length(hits)) return(data.frame(start = integer(0), end = integer(0), cat = character(0), phrase = character(0)))
  h <- do.call(rbind, hits)
  h <- h[order(h$start, -nchar(h$phrase)), ]
  # drop a hit nested inside an earlier, longer one ("low" inside "very low")
  keep <- rep(TRUE, nrow(h)); last_end <- -1L
  for (i in seq_len(nrow(h))) { if (h$start[i] <= last_end) keep[i] <- FALSE else last_end <- h$end[i] }
  h <- h[keep, ]
  rownames(h) <- NULL
  h
}

#' The highest category among those named in a string (NA when none).
max_category <- function(cats) {
  cats <- cats[!is.na(cats) & cats %in% CATEGORIES]
  if (!length(cats)) return(NA_character_)
  CATEGORIES[max(CATEGORY_RANK[cats])]
}
