# The census of candidate reports: which copies of FWC's weekly status report and of NOAA's HAB-OFS
# bulletins exist in the public record, before any text is read. Each candidates_* function returns a
# data frame with one row per candidate copy (source, a key, the URL to fetch, the archive copy when
# the URL is a capture, the date the copy is known to carry when the index tells it) and writes
# nothing; scripts/01_census.R writes the lists and the census table and figure.

# FWC's status page over the years --------------------------------------------------------------

#' The four homes of FWC's "Red Tide Current Status" page, with the CDX pattern that finds the
#' captures, the era the format is expected to follow, and the paths that count as the page itself.
FWC_PAGES <- data.frame(
  page    = c("floridamarine", "research_myfwc", "events_status", "statewide"),
  pattern = c("floridamarine.org/features/view_article.asp?id=9670",
              "research.myfwc.com/features/view_article.asp?id=9670",
              "myfwc.com/research/redtide/events/status/statewide*",
              "myfwc.com/research/redtide/statewide*"),
  era     = c("fwri", "fwri", "myfwc", "by_date"),
  stringsAsFactors = FALSE)

#' Is this archived URL the status page itself (not a script, a print view or a sub-page)?
is_status_page <- function(original, page) {
  path <- sub("^https?://(www\\.)?", "", original)
  path <- sub("[#].*$", "", path)
  base <- sub("[?].*$", "", path)
  switch(page,
    floridamarine  = grepl("^floridamarine\\.org(:80)?/features/view_article\\.asp\\?id=9670$", path, ignore.case = TRUE),
    research_myfwc = grepl("^research\\.myfwc\\.com(:80)?/features/view_article\\.asp\\?id=9670$", path, ignore.case = TRUE),
    events_status  = grepl("^myfwc\\.com(:80)?/research/redtide/events/status/(statewide|red-tide-statewide)/?$", base, ignore.case = TRUE),
    statewide      = grepl("^myfwc\\.com(:80)?/research/redtide/statewide/?$", base, ignore.case = TRUE),
    FALSE)
}

#' Captures of FWC's status page in the Wayback Machine: one row per distinct capture (identical
#' consecutive captures collapsed on their digest), with the raw and the rewritten capture URLs.
candidates_fwc_web <- function(hoard = "hoard", pages = FWC_PAGES$page, force = FALSE) {
  out <- list()
  for (pg in pages) {
    row <- FWC_PAGES[FWC_PAGES$page == pg, ]
    caps <- cdx_captures(row$pattern, fields = c("timestamp", "original", "digest", "statuscode", "mimetype", "length"),
                         filters = c("statuscode:200", "mimetype:text/html"), collapse = "digest", hoard = hoard, force = force)
    if (!nrow(caps)) next
    keep <- vapply(caps$original, is_status_page, logical(1), page = pg)
    caps <- caps[keep, , drop = FALSE]
    if (!nrow(caps)) next
    caps <- caps[!duplicated(caps$digest), , drop = FALSE]
    d <- as.Date(substr(caps$timestamp, 1, 8), "%Y%m%d")
    era <- if (row$era == "by_date") ifelse(d < as.Date("2019-01-01"), "myfwc", "current") else row$era
    out[[pg]] <- data.frame(source = "fwc_web", page = pg, key = paste0(pg, "_", caps$timestamp),
                            url = wayback_raw_url(caps$timestamp, caps$original), page_url = wayback_page_url(caps$timestamp, sub(":80/", "/", caps$original, fixed = TRUE)),
                            original = caps$original, archive_timestamp = caps$timestamp, capture_date = format(d),
                            yrmo = format(d, "%Y%m"), digest = caps$digest, length = suppressWarnings(as.integer(caps$length)),
                            era_guess = era, stringsAsFactors = FALSE)
  }
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  res[order(res$archive_timestamp, res$page), ]
}

# FWC's GovDelivery bulletins ---------------------------------------------------------------------

GOVDELIVERY_BASE <- "https://content.govdelivery.com/accounts/FLFFWCC/bulletins/"

#' The hex id of a GovDelivery bulletin URL (lowercase), NA when the URL is not a bulletin page.
govdelivery_id <- function(url) {
  m <- regmatches(url, regexpr("accounts/FLFFWCC/bulletins/([0-9a-fA-F]+)", url))
  id <- tolower(sub("accounts/FLFFWCC/bulletins/", "", m))
  out <- rep(NA_character_, length(url)); out[regexpr("accounts/FLFFWCC/bulletins/([0-9a-fA-F]+)", url) > 0] <- id
  out
}

#' Does a bulletin title name a red tide status report?
#' @return "report" for the weekly report, "midweek" for a midweek update, "other_redtide" when red tide is
#'   in the title but the pattern of a status report is not, NA otherwise.
classify_bulletin_title <- function(title) {
  t <- tolower(title)
  rt <- grepl("red[ -]?tide", t)
  mid <- grepl("mid-?week", t)
  rep <- grepl("report|status|update|conditions", t)
  ifelse(!rt, NA_character_, ifelse(mid, "midweek", ifelse(rep, "report", "other_redtide")))
}

#' The date a bulletin title carries: "Red Tide Report 1.20.17", "Red Tide Report (August 17, 2018)",
#' "Red Tide Status Update for December 29, 2021", "Red Tide Midweek Update for March 2, 2022".
title_date <- function(title) {
  d <- rep(as.Date(NA), length(title))
  m <- regmatches(title, regexpr("(January|February|March|April|May|June|July|August|September|October|November|December)\\.? +[0-9]{1,2},? +[0-9]{4}", title, ignore.case = TRUE))
  hit <- regexpr("(January|February|March|April|May|June|July|August|September|October|November|December)\\.? +[0-9]{1,2},? +[0-9]{4}", title, ignore.case = TRUE) > 0
  if (any(hit)) d[hit] <- as.Date(gsub("\\.|,", "", m), "%B %d %Y")
  num <- regexpr("\\b([0-9]{1,2})[./-]([0-9]{1,2})[./-]([0-9]{2,4})\\b", title)
  nh <- num > 0 & is.na(d)
  if (any(nh)) {
    s <- regmatches(title, num)[nh[num > 0]]
    parts <- strsplit(s, "[./-]")
    d[nh] <- as.Date(vapply(parts, function(p) {
      y <- as.integer(p[3]); if (y < 100) y <- y + 2000
      sprintf("%04d-%02d-%02d", y, as.integer(p[1]), as.integer(p[2]))
    }, character(1)))
  }
  d
}

#' The title, the sent line and a short status of one bulletin page's HTML.
bulletin_head <- function(html) {
  title <- regmatches(html, regexpr("<title>[^<]*</title>", html, ignore.case = TRUE))
  title <- if (length(title)) trimws(gsub("\\s+", " ", gsub("</?title>", "", title, ignore.case = TRUE))) else NA_character_
  sent <- regmatches(html, regexpr("sent this bulletin at [0-9]{2}/[0-9]{2}/[0-9]{4} [0-9]{2}:[0-9]{2} [AP]M [A-Z]{3,4}", html))
  sent <- if (length(sent)) sub("sent this bulletin at ", "", sent) else NA_character_
  list(title = title, sent = sent)
}

#' Every FLFFWCC bulletin the Wayback index knows, with its title read from the live page (or from
#' the archived copy when the live page is gone) and a classification of the title.
#' @param titles  FALSE lists the URLs only (seconds); TRUE fetches one page per bulletin (about 1.2 s each).
#' @param ids     restrict the title fetch to these ids (a resumable run can be split).
#' @param seed_ids bulletin ids known from elsewhere (the hand-made evidence table, a search): the
#'   archive's index lists few of the status bulletins, and a known id is a live page to read.
candidates_govdelivery <- function(hoard = "hoard", titles = TRUE, ids = NULL, seed_ids = character(0), force = FALSE, progress = TRUE) {
  caps <- cdx_captures("content.govdelivery.com/accounts/FLFFWCC/bulletins/*", fields = c("timestamp", "original", "digest", "statuscode"),
                       filters = "statuscode:200", collapse = "urlkey", hoard = hoard, force = force)
  caps$id <- govdelivery_id(caps$original)
  caps <- caps[!is.na(caps$id), ]
  first <- tapply(caps$timestamp, caps$id, min)
  seed_ids <- setdiff(tolower(seed_ids[!is.na(seed_ids) & nzchar(seed_ids)]), names(first))
  all_ids <- c(names(first), seed_ids)
  first_all <- c(unname(first), rep(NA_character_, length(seed_ids)))
  cand <- data.frame(source = "fwc_govdelivery", id = all_ids, key = paste0("gd_", all_ids),
                     url = paste0(GOVDELIVERY_BASE, all_ids), first_capture = first_all,
                     archive_url = ifelse(is.na(first_all), NA_character_, wayback_raw_url(first_all, paste0(GOVDELIVERY_BASE, all_ids))),
                     seeded = c(rep(FALSE, length(first)), rep(TRUE, length(seed_ids))),
                     stringsAsFactors = FALSE)
  cand <- cand[order(cand$first_capture), ]
  rownames(cand) <- NULL
  cand$title <- NA_character_; cand$sent_at <- NA_character_; cand$http_status <- NA_integer_; cand$title_from <- NA_character_
  if (!titles) return(cand)
  todo <- if (is.null(ids)) seq_len(nrow(cand)) else which(cand$id %in% ids)
  t0 <- Sys.time()
  for (k in seq_along(todo)) {
    i <- todo[k]
    r <- polite_get(cand$url[i], hoard, ext = "html")
    from <- "live"
    if ((is.na(r$status) || r$status != 200L) && !is.na(cand$archive_url[i])) {
      r2 <- polite_get(cand$archive_url[i], hoard, ext = "html")
      if (!is.na(r2$status) && r2$status == 200L) { r <- r2; from <- "wayback" }
    }
    cand$http_status[i] <- r$status
    if (!is.na(r$status) && r$status == 200L && !is.na(r$file)) {
      h <- bulletin_head(read_text_utf8(r$file))
      cand$title[i] <- h$title; cand$sent_at[i] <- h$sent; cand$title_from[i] <- from
    }
    if (progress && (k %% 100 == 0 || k == length(todo)))
      message(sprintf("  titles %d/%d (%.0f s)", k, length(todo), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }
  cand$kind <- classify_bulletin_title(cand$title)
  cand$title_date <- format(title_date(cand$title))
  cand$sent_date <- format(as.Date(substr(cand$sent_at, 1, 10), "%m/%d/%Y"))
  # the report date: the title's, unless the sent date is more than a day away (a typo in the title:
  # "Red Tide Report 2.7.17" sent on February 10, 2017), then the machine-recorded sent date
  td <- as.Date(cand$title_date); sd <- as.Date(cand$sent_date)
  far <- !is.na(td) & !is.na(sd) & abs(as.numeric(td - sd)) > 1
  cand$report_date <- ifelse(!is.na(td) & !far, cand$title_date, ifelse(!is.na(sd), cand$sent_date, cand$title_date))
  cand$title_sent_far <- far
  cand$yrmo <- ifelse(is.na(cand$report_date), NA_character_, format(as.Date(cand$report_date), "%Y%m"))
  cand
}

# NOAA HAB-OFS bulletins ---------------------------------------------------------------------------

NCEI_COLLECTION_URL <- "https://www.ncei.noaa.gov/access/metadata/landing-page/bin/iso?id=gov.noaa.nodc:NOS-HABOFS-FL-TX"

#' The links of an Apache-style directory listing (relative names, folders end in /).
list_dir <- function(url, hoard = "hoard") {
  r <- polite_get(url, hoard, ext = "html")
  if (is.na(r$status) || r$status != 200L) return(character(0))
  html <- read_text_utf8(r$file)
  hrefs <- regmatches(html, gregexpr("href=\"[^\"]+\"", html))[[1]]
  hrefs <- sub("^href=\"", "", sub("\"$", "", hrefs))
  hrefs <- hrefs[!grepl("^[?/]|^\\.\\./|^http", hrefs)]
  unique(hrefs)
}

#' The PDF bulletins of one NCEI accession: the HTTPS tree, its highest version, every .pdf under
#' data/0-data/ (recursion limited to folders that can hold bulletins).
accession_pdfs <- function(accession, hoard = "hoard", max_depth = 4) {
  acc <- sprintf("%07d", as.integer(accession))
  page <- polite_get(paste0("https://www.ncei.noaa.gov/archive/accession/", acc), hoard, ext = "html")
  tree <- NA_character_
  if (!is.na(page$status) && page$status == 200L) {
    html <- read_text_utf8(page$file)
    m <- regmatches(html, regexpr(sprintf("arc[0-9]{4}/%s/?", acc), html))
    if (length(m)) tree <- paste0("https://www.ncei.noaa.gov/data/oceans/archive/", sub("/?$", "/", m))
  }
  if (is.na(tree)) return(data.frame())
  vers <- grep("^[0-9]+\\.[0-9]+/$", list_dir(tree, hoard), value = TRUE)
  if (!length(vers)) return(data.frame())
  ver <- vers[which.max(as.numeric(sub("/$", "", vers)))]
  root <- paste0(tree, ver, "data/0-data/")
  skip <- "^(image|images|imagery|netcdf|nc|hdf|hdf4|geotiff|tif|gis|kml|shapefile|shp|png|jpg|csv|txt|json)/$"
  pdfs <- character(0)
  walk <- function(url, depth) {
    items <- list_dir(url, hoard)
    files <- items[grepl("\\.pdf$", items, ignore.case = TRUE)]
    if (length(files)) pdfs <<- c(pdfs, paste0(url, files))   # paste0(url, character(0)) would return url itself
    if (depth < max_depth) for (d in items[grepl("/$", items) & !grepl(skip, tolower(items))]) walk(paste0(url, d), depth + 1)
  }
  walk(root, 1)
  if (!length(pdfs)) return(data.frame())
  fn <- basename(pdfs)
  m <- regmatches(fn, regexec("^HAB(\\d{8})_(\\d{4})(\\d{2,3})_([A-Za-z]+)\\.pdf$", fn, ignore.case = TRUE))
  parsed <- t(vapply(m, function(x) if (length(x) == 5) x[2:5] else rep(NA_character_, 4), character(4)))
  data.frame(source = "noaa_habofs", accession = acc, version = sub("/$", "", ver), url = pdfs, file = fn,
             report_date = ifelse(is.na(parsed[, 1]), NA, format(as.Date(parsed[, 1], "%Y%m%d"))),
             seq = parsed[, 3], region = toupper(parsed[, 4]), stringsAsFactors = FALSE)
}

#' The HAB-OFS accessions of the Gulf of Mexico / Florida collection: ids and their stated date ranges.
ncei_habofs_accessions <- function(hoard = "hoard", force = FALSE, known = c(208634, 160331, 161136, 161142, 279229, 279700, 289773)) {
  r <- polite_get(NCEI_COLLECTION_URL, hoard, ext = "html", force = force)
  ids <- character(0)
  if (!is.na(r$status) && r$status == 200L) {
    html <- read_text_utf8(r$file)
    ids <- c(sub("gov\\.noaa\\.nodc:", "", regmatches(html, gregexpr("gov\\.noaa\\.nodc:[0-9]{7}", html))[[1]]),
             sub("accession/", "", regmatches(html, gregexpr("accession/[0-9]{7}", html))[[1]]))
    ids <- unique(ids)
  }
  ids <- sort(unique(c(ids, sprintf("%07d", known))))
  out <- lapply(ids, function(acc) {
    p <- polite_get(paste0("https://www.ncei.noaa.gov/archive/accession/", acc), hoard, ext = "html")
    title <- NA_character_; from <- NA_character_; to <- NA_character_
    if (!is.na(p$status) && p$status == 200L) {
      html <- read_text_utf8(p$file)
      t <- regmatches(html, regexpr("<title>[^<]*</title>", html))
      if (length(t)) title <- trimws(gsub("\\s+", " ", gsub("</?title>", "", t)))
      rng <- regmatches(title, regexec("from ([0-9]{4}-[0-9]{2}-[0-9]{2}) to ([0-9]{4}-[0-9]{2}-[0-9]{2}|present)", title))[[1]]
      if (length(rng) == 3) { from <- rng[2]; to <- rng[3] }
    }
    data.frame(accession = acc, title = title, date_from = from, date_to = to, http_status = p$status, stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

#' Every HAB-OFS bulletin PDF of the Florida regions in the NCEI archive.
candidates_noaa <- function(hoard = "hoard", accessions = NULL, force = FALSE, progress = TRUE) {
  acc <- if (is.null(accessions)) ncei_habofs_accessions(hoard, force = force) else data.frame(accession = sprintf("%07d", as.integer(accessions)), stringsAsFactors = FALSE)
  out <- list()
  for (a in acc$accession) {
    p <- accession_pdfs(a, hoard)
    if (progress) message(sprintf("  accession %s: %d PDFs", a, nrow(p)))
    if (nrow(p)) out[[a]] <- p
  }
  res <- do.call(rbind, out)
  if (is.null(res)) return(data.frame())
  rownames(res) <- NULL
  res$in_scope <- res$region %in% c("SFL", "NWFL", "EFL", "FL")
  res$key <- paste0("noaa_", sub("\\.pdf$", "", res$file, ignore.case = TRUE))
  res$yrmo <- ifelse(is.na(res$report_date), NA_character_, format(as.Date(res$report_date), "%Y%m"))
  res[order(res$report_date, res$file), ]
}

# The census table and figure -----------------------------------------------------------------------

#' All months of the record as YYYYMM, 1985-01 to the given last month.
all_yrmo <- function(last = format(Sys.Date(), "%Y%m")) {
  y <- 1985:as.integer(substr(last, 1, 4))
  ym <- sprintf("%04d%02d", rep(y, each = 12), 1:12)
  ym[ym <= last]
}

#' Counts per month and source of the candidates: fwc_web distinct capture days, fwc_govdelivery
#' red tide bulletins, noaa_habofs in-scope bulletins.
census_table <- function(web, gd, noaa, last = format(Sys.Date(), "%Y%m")) {
  ym <- all_yrmo(last)
  cnt <- function(keys, months) { t <- table(factor(months[!is.na(months)], levels = ym)); as.integer(t) }
  web_days <- if (nrow(web)) unique(web[, c("capture_date", "yrmo")]) else data.frame(capture_date = character(0), yrmo = character(0))
  gd_rt <- if (nrow(gd)) gd[!is.na(gd$kind) & gd$kind %in% c("report", "midweek"), ] else gd
  noaa_in <- if (nrow(noaa)) noaa[noaa$in_scope, ] else noaa
  data.frame(yrmo = ym, year = as.integer(substr(ym, 1, 4)), month = as.integer(substr(ym, 5, 6)),
             fwc_web_days = cnt(NULL, web_days$yrmo), fwc_web_captures = cnt(NULL, web$yrmo),
             fwc_govdelivery = cnt(NULL, gd_rt$yrmo), noaa_habofs = cnt(NULL, noaa_in$yrmo), stringsAsFactors = FALSE)
}

#' The census figure: stacked monthly bars by source over 1985-2026 and a strip of the months with any FWC candidate.
census_figure <- function(tab, file, title = "Candidate reports per month by source") {
  open_png(file, width = 2400, height = 1100, res = 180)
  on.exit(dev.off())
  layout(matrix(1:2, 2), heights = c(5, 1.2))
  par(mar = c(1.5, 4.2, 2.5, 1), mgp = c(2.4, 0.6, 0), cex = 0.9, xaxs = "i")
  m <- rbind(fwc_web = tab$fwc_web_days, fwc_govdelivery = tab$fwc_govdelivery, noaa_habofs = tab$noaa_habofs)
  cols <- c(fwc_web = "#1f5fa8", fwc_govdelivery = "#6aa5e0", noaa_habofs = "#e08b2b")
  n <- ncol(m)
  bp <- barplot(m, col = cols, border = NA, space = 0, names.arg = rep("", n), ylab = "candidates in the month", main = title, las = 1)
  yrs <- which(tab$month == 1 & tab$year %% 5 == 0)
  axis(1, at = bp[yrs], labels = tab$year[yrs], tick = TRUE, cex.axis = 0.9)
  legend("topleft", bty = "n", fill = cols, border = NA, legend = c("FWC status page captures (distinct days)", "FWC GovDelivery bulletins (red tide)", "NOAA HAB-OFS bulletins (Florida regions)"))
  par(mar = c(3, 4.2, 1.6, 1))
  any_fwc <- (tab$fwc_web_days + tab$fwc_govdelivery) > 0
  plot(NA, xlim = range(bp) + c(-0.5, 0.5), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "")
  rect(bp - 0.5, 0.15, bp + 0.5, 0.85, col = ifelse(any_fwc, "#1f5fa8", ifelse(tab$noaa_habofs > 0, "#e08b2b", "gray85")), border = NA)
  axis(1, at = bp[yrs], labels = tab$year[yrs], cex.axis = 0.9)
  mtext("Months with an FWC candidate (blue), with NOAA bulletins only (orange), with neither (gray)", side = 3, line = 0.2, cex = 0.8, adj = 0)
  invisible(file)
}

#' Open a PNG device: ragg when installed, else grDevices::png.
open_png <- function(file, width, height, res) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png(file, width = width, height = height, res = res, background = "white")
  else grDevices::png(file, width = width, height = height, res = res, type = "cairo")
}
