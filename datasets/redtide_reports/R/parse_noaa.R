# Parsing NOAA's HAB-OFS bulletins (the second source). Three templates over the years: the
# experimental bulletins of 2004 (an "Analysis" narrative by region), the classic bulletins of
# 2005-2017 (a "Conditions Report" box, then "Analysis"), and the geospatial bulletins of 2018-2021
# ("Region:", "Conditions Report", "Recently Reported Impacts (Listed by County)"). The date and
# the region come from the file name; the text gives the conditions sentence verbatim, the counties
# it names, whether a bloom is present, the impacts reported, and any concentration categories.

PARSER_VERSION_NOAA <- "1"

NOAA_REGION <- c(SFL = "sw", NWFL = "nw", EFL = "ec", FL = "sw")

#' The lines of a named block: from the line matching `from` to the first line matching any of `to`.
block_lines <- function(lines, from, to, max_lines = 60) {
  i <- grep(from, lines, ignore.case = TRUE)
  if (!length(i)) return(character(0))
  i <- i[1]
  rest <- lines[seq(i + 1L, min(length(lines), i + max_lines))]
  j <- which(Reduce(`|`, lapply(to, function(p) grepl(p, rest, ignore.case = TRUE))))
  if (length(j)) rest <- rest[seq_len(min(j) - 1L)]
  rest[nzchar(trimws(rest))]
}

#' Join lines of a PDF column into one string, mending words hyphenated at a line end ("north-" +
#' "ern" = "northern") but not a suspended hyphen ("along- and offshore").
join_hyphenated <- function(lines) {
  if (!length(lines)) return("")
  out <- lines[1]
  for (l in lines[-1]) {
    if (grepl("[a-z]{2,}-$", out) && grepl("^[a-z]", l) && !grepl("^(and|or|to)\\b", l)) out <- paste0(sub("-$", "", out), l)
    else out <- paste(out, l)
  }
  gsub("\\s+", " ", out)
}

#' Parse one NOAA bulletin text.
#' @param meta the sidecar list (report_date, region, file).
parse_noaa_text <- function(text, meta) {
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  flags <- character(0)
  date <- as.Date(meta$report_date)
  region <- if (!is.null(meta$region) && meta$region %in% names(NOAA_REGION)) NOAA_REGION[[meta$region]] else NA_character_
  # the conditions block, by template
  cond <- block_lines(lines, "^Conditions Report", c("^Analysis", "^Health information", "^Recently Reported Impacts", "^Definition of respiratory", "^For recent, local observations", "^Instructions for viewing"))
  template <- "classic"
  if (!length(cond)) {
    cond <- block_lines(lines, "^Analysis", c("^-[A-Z]", "^Please note the following restrictions", "^Satellite chlorophyll", "^Wind conditions"))
    template <- "experimental"
    if (!length(cond)) { cond <- head(lines[nzchar(lines)], 8); template <- "unknown"; flags <- c(flags, "noaa_no_conditions_block") }
  }
  if (any(grepl("^Recently Reported Impacts", lines))) template <- "geospatial"
  cond_text <- join_hyphenated(cond)
  sentences <- split_sentences(cond_text)
  sentences <- sentences[!grepl("^(SW|NW|E|NE|SE) Florida:$", sentences)]
  key <- if (length(sentences)) sub("^(SW|NW|NE|SE|E) Florida:\\s*", "", sentences[1]) else NA_character_
  counties <- unique(find_counties(cond_text))
  # bloom present
  cl <- tolower(cond_text)
  no_bloom <- grepl("no (harmful algal )?bloom|not present|no bloom|bloom (has|have) (dissipated|ended|subsided)|has not been (identified|observed)|not been detected", cl)
  yes_bloom <- grepl("bloom (has been identified|persists|continues|is present|remains|was identified|is located|extends)|a harmful algal bloom|concentrations of karenia brevis .*(are|is|were|was) present|(medium|high|low|very low)[^.]*concentrations", cl)
  bloom <- if (yes_bloom && !grepl("^not present", cl)) "yes" else if (no_bloom) "no" else "not_stated"
  if (grepl("^not present to (low|very low|medium|high)", cl)) bloom <- "yes"
  # concentration categories: category phrases followed by "concentration" within 40 characters, or NOAA's "'Low a'" quoting
  cats <- find_categories(cond_text)
  keep <- vapply(seq_len(nrow(cats)), function(i) grepl("concentration|cells|levels of k", tolower(substr(cond_text, cats$end[i], cats$end[i] + 45))), logical(1))
  mx <- max_category(cats$cat[keep])
  if (nrow(cats) && !any(keep)) flags <- c(flags, "category_unparsed")
  # impacts: the geospatial block, else the analysis narrative
  fk <- list(value = "not_stated", counties = character(0)); ri <- fk
  if (template == "geospatial") {
    imp <- block_lines(lines, "^Recently Reported Impacts", c("^Definition of respiratory", "^None$", "^Very low$"))
    get <- function(label) {
      l <- imp[grepl(paste0("^", label, ":"), imp, ignore.case = TRUE)]
      if (!length(l)) return(list(value = "not_stated", counties = character(0)))
      v <- trimws(sub("^[^:]*:\\s*", "", l[1]))
      if (grepl("^none", v, ignore.case = TRUE) || !nzchar(v)) list(value = "no", counties = character(0)) else list(value = "yes", counties = find_counties(v))
    }
    ri <- get("Respiratory irritation"); fk <- get("Dead fish")
  } else {
    ana <- block_lines(lines, "^Analysis", c("^-[A-Z][a-z]+", "^Please note the following restrictions", "^Satellite chlorophyll", "^Wind conditions", "^Cell concentration sampling"))
    ana_text <- join_hyphenated(ana)
    ss <- split_sentences(paste(cond_text, ana_text))
    fk <- impact_of(ss, "dead fish|fish kills?|fish mortalit")
    ri <- impact_of(ss, "respiratory irritation")
  }
  title <- lines[grepl("Harmful Algal Bloom Bulletin", lines)][1]
  quality <- if (!is.na(key) && !is.na(date)) "full" else if (!is.na(key)) "partial" else "text_only"
  if (nchar(text) < 200) { flags <- c(flags, "noaa_scanned_empty"); quality <- "text_only" }
  report <- data.frame(
    report_date = format(date), title = if (is.na(title)) "Gulf of Mexico Harmful Algal Bloom Bulletin" else title, era = "habofs",
    regions = ifelse(is.na(region), "", region), regions_none = if (bloom == "no" && !is.na(region)) region else "",
    period_start = NA_character_, period_end = NA_character_, period_derived = "no",
    bloom_statement = bloom, bloom_reported = if (is.na(mx)) NA_character_ else if (mx %in% c("medium", "high")) "yes" else "no",
    max_category = mx, county_categories = NA_character_, counties_detected = paste(if (bloom == "yes") counties else character(0), collapse = ";"),
    counties_bloom = "", fish_kills = fk$value, fish_kill_counties = paste(fk$counties, collapse = ";"),
    respiratory = ri$value, respiratory_counties = paste(ri$counties, collapse = ";"), key_sentence = key,
    parser = paste0("parse_noaa_text/", template), parser_version = PARSER_VERSION_NOAA, parse_quality = quality,
    parse_flags = paste(flags, collapse = ";"), stringsAsFactors = FALSE)
  list(report = report, counties = data.frame(county = character(0), cat_min = character(0), cat_max = character(0), n_samples = integer(0), qualifier = character(0), region = character(0), verbatim = character(0), stringsAsFactors = FALSE), flags = flags)
}
