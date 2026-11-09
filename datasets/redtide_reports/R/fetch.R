# Polite fetching with a local hoard, and the Wayback Machine's CDX index.
# Every byte fetched lands in hoard/<host>/<sha1 of the URL>.<ext> with a row in hoard/index.csv
# (url, file, fetched_at, status, bytes, sha256, final_url, content_type); a URL already fetched
# with status 200 is served from the hoard, so every script that fetches is resumable.

USER_AGENT <- "redtide_reports/0.1 (research dataset of WFS-FEM; https://github.com/WFS-FEM/WFS-Portal)"

#' Minimum seconds between two requests to the same host (the archive asks for restraint).
HOST_SPACING <- c("web.archive.org" = 3, "content.govdelivery.com" = 1, "myfwc.com" = 1, "www.myfwc.com" = 1,
                  "www.ncei.noaa.gov" = 0.5, "ncei.noaa.gov" = 0.5, "coastalscience.noaa.gov" = 1)
HOST_SPACING_DEFAULT <- 1

.fetch_state <- new.env(parent = emptyenv())

url_host <- function(url) sub("^[a-zA-Z]+://([^/:?#]+).*$", "\\1", url)

#' Wait until the host's spacing has elapsed since its last request.
wait_for_host <- function(host) {
  gap <- if (host %in% names(HOST_SPACING)) HOST_SPACING[[host]] else HOST_SPACING_DEFAULT
  last <- .fetch_state$last[[host]]
  if (!is.null(last)) {
    left <- gap - as.numeric(difftime(Sys.time(), last, units = "secs"))
    if (left > 0) Sys.sleep(left)
  }
  invisible(NULL)
}

#' The hoard index as a data frame (read once per session, then kept in memory). The folder is
#' created first so that its normalized path, the cache key, is the same before and after the first
#' write (on Linux a missing relative folder normalizes to itself, an existing one to its absolute path).
hoard_index <- function(hoard = "hoard") {
  dir.create(hoard, showWarnings = FALSE, recursive = TRUE)
  key <- normalizePath(hoard, winslash = "/", mustWork = FALSE)
  idx <- .fetch_state$index[[key]]
  if (is.null(idx)) {
    f <- file.path(hoard, "index.csv")
    idx <- if (file.exists(f)) utils::read.csv(f, stringsAsFactors = FALSE, colClasses = "character") else
      data.frame(url = character(0), file = character(0), fetched_at = character(0), status = character(0),
                 bytes = character(0), sha256 = character(0), final_url = character(0), content_type = character(0),
                 stringsAsFactors = FALSE)
    .fetch_state$index[[key]] <- idx
  }
  idx
}

#' Append one row to the hoard index, on disk and in memory.
hoard_record <- function(row, hoard = "hoard") {
  dir.create(hoard, showWarnings = FALSE, recursive = TRUE)
  key <- normalizePath(hoard, winslash = "/", mustWork = FALSE)
  idx <- hoard_index(hoard)   # before the write: a fresh index must not be read back from a file still open
  f <- file.path(hoard, "index.csv")
  new <- !file.exists(f)
  con <- file(f, open = "ab")
  utils::write.table(row, con, sep = ",", row.names = FALSE, col.names = new, qmethod = "double", eol = "\n")
  close(con)
  .fetch_state$index[[key]] <- rbind(idx, row[names(idx)])
  invisible(row)
}

#' The extension a fetched body is stored with: from the caller, else the content type, else the URL.
guess_ext <- function(url, content_type = "", ext = NULL) {
  if (!is.null(ext)) return(ext)
  ct <- tolower(content_type)
  if (grepl("pdf", ct)) return("pdf")
  if (grepl("json", ct)) return("json")
  if (grepl("html", ct)) return("html")
  if (grepl("text/plain", ct)) return("txt")
  path <- sub("[?#].*$", "", url)
  e <- tolower(tools::file_ext(path))
  if (nzchar(e) && nchar(e) <= 4) e else "bin"
}

#' Does a 200 body look like a transient failure page? The Internet Archive answers an outage with a
#' 200 HTML page titled "Temporarily Offline" (and its proxy with 5xx HTML), and a CDX query that
#' comes back as HTML is not a result. Such a body is never stored; the request is retried.
looks_transient <- function(body, host, ext) {
  n <- min(length(body), 4000L)
  if (!n) return(FALSE)
  b <- body[seq_len(n)]
  b <- b[b >= as.raw(32L) & b <= as.raw(126L) | b == as.raw(10L) | b == as.raw(13L) | b == as.raw(9L)]   # ASCII only: safe on binary bodies
  head <- tolower(rawToChar(b))
  if (grepl("web.archive.org", host, fixed = TRUE) && grepl("temporarily offline|<title>50[0-9] |gateway time-out|service unavailable", head)) return(TRUE)
  if (identical(ext, "json") && grepl("^\\s*<", head)) return(TRUE)
  FALSE
}

#' Fetch a URL politely into the hoard.
#' @param force   fetch again even when the hoard holds a 200 copy.
#' @param tries   attempts on 429, 5xx, transient pages and transport errors (backoff 10, 30, 90, 180 s, or Retry-After).
#' @return list(url, file, status, cached, final_url, content_type, bytes, sha256); file is NA when
#'   nothing was stored (a 404 or a final failure), status NA on a transport failure.
polite_get <- function(url, hoard = "hoard", ext = NULL, force = FALSE, tries = 4L, timeout = 180, quiet = TRUE) {
  idx <- hoard_index(hoard)
  hit <- idx[idx$url == url, , drop = FALSE]
  if (!force && nrow(hit)) {
    hit <- hit[nrow(hit), ]
    if (hit$status == "200" && file.exists(file.path(hoard, hit$file)))
      return(list(url = url, file = file.path(hoard, hit$file), status = 200L, cached = TRUE, final_url = hit$final_url,
                  content_type = hit$content_type, bytes = as.integer(hit$bytes), sha256 = hit$sha256))
    if (hit$status %in% c("404", "410"))
      return(list(url = url, file = NA_character_, status = as.integer(hit$status), cached = TRUE, final_url = hit$final_url,
                  content_type = hit$content_type, bytes = 0L, sha256 = NA_character_))
  }
  host <- url_host(url)
  backoff <- c(10, 30, 90, 180)
  status <- NA_integer_; final_url <- NA_character_; content_type <- ""; body <- NULL; msg <- ""
  plain <- FALSE   # after a decoding failure ("Memory allocation failed" on a few archived pages) the retry asks for no compression
  for (i in seq_len(tries)) {
    wait_for_host(host)
    h <- curl::new_handle(useragent = USER_AGENT, followlocation = TRUE, timeout = timeout, failonerror = FALSE,
                          accept_encoding = if (plain) "identity" else "gzip", maxredirs = 10)
    r <- tryCatch(curl::curl_fetch_memory(url, handle = h), error = function(e) e)
    .fetch_state$last[[host]] <- Sys.time()
    if (inherits(r, "error")) {
      status <- NA_integer_; msg <- conditionMessage(r)
      if (grepl("Memory allocation|decod|encoding", msg, ignore.case = TRUE)) plain <- TRUE
    } else {
      status <- as.integer(r$status_code); final_url <- r$url
      hdr <- tryCatch(curl::parse_headers_list(r$headers), error = function(e) list())
      content_type <- if (!is.null(hdr[["content-type"]])) hdr[["content-type"]] else ""
      body <- r$content
      if (status == 200L && looks_transient(body, host, ext)) { status <- 503L; body <- NULL; msg <- "transient page" }
      if (status == 200L) break
      if (status %in% c(404L, 410L, 403L, 401L)) break
      ra <- suppressWarnings(as.numeric(hdr[["retry-after"]]))
    }
    if (i < tries) {
      wait <- if (!inherits(r, "error") && length(ra) && !is.na(ra)) min(ra, 600) else backoff[i]
      if (!quiet) message(sprintf("  %s -> %s; retry %d in %.0f s", url, if (is.na(status)) msg else status, i, wait))
      Sys.sleep(wait)
    }
  }
  file <- NA_character_; bytes <- 0L; sha <- NA_character_
  if (!is.na(status) && status == 200L && length(body)) {
    e <- guess_ext(url, content_type, ext)
    rel <- file.path(gsub("[^A-Za-z0-9.-]", "_", host), paste0(digest::digest(url, algo = "sha1", serialize = FALSE), ".", e))
    dir.create(file.path(hoard, dirname(rel)), showWarnings = FALSE, recursive = TRUE)
    writeBin(body, file.path(hoard, rel))
    file <- rel; bytes <- length(body); sha <- digest::digest(body, algo = "sha256", serialize = FALSE)
  }
  hoard_record(data.frame(url = url, file = ifelse(is.na(file), "", file), fetched_at = now_iso(),
                          status = ifelse(is.na(status), "", status), bytes = bytes, sha256 = ifelse(is.na(sha), "", sha),
                          final_url = ifelse(is.na(final_url), "", final_url), content_type = content_type,
                          stringsAsFactors = FALSE), hoard)
  list(url = url, file = if (is.na(file)) NA_character_ else file.path(hoard, file), status = status, cached = FALSE,
       final_url = final_url, content_type = content_type, bytes = bytes, sha256 = sha)
}

# The Wayback Machine ------------------------------------------------------------------------------

#' Captures of a URL pattern from the CDX index.
#' @param url_pattern  as the CDX API takes it ("example.org/path", "example.org/path*" with match_type prefix).
#' @param match_type   NULL (exact, or prefix when the pattern ends in *), "exact", "prefix", "host", "domain".
#' @param filters      CDX filters, each "field:regex" (repeated); "statuscode:200" by default.
#' @param collapse     a CDX collapse spec ("digest", "timestamp:8", "urlkey"), or NULL.
#' @return a data frame with the fields asked for (character), zero rows when there are none.
cdx_captures <- function(url_pattern, match_type = NULL, fields = c("timestamp", "original", "digest", "statuscode", "mimetype", "length"),
                         filters = "statuscode:200", collapse = NULL, from = NULL, to = NULL, limit = NULL, hoard = "hoard", force = FALSE) {
  enc <- function(v) utils::URLencode(as.character(v), reserved = TRUE)
  q <- c(paste0("url=", enc(url_pattern)), "output=json", paste0("fl=", enc(paste(fields, collapse = ","))))
  if (!is.null(match_type)) q <- c(q, paste0("matchType=", match_type))
  for (f in filters) q <- c(q, paste0("filter=", enc(f)))
  if (!is.null(collapse)) q <- c(q, paste0("collapse=", enc(collapse)))
  if (!is.null(from)) q <- c(q, paste0("from=", from))
  if (!is.null(to)) q <- c(q, paste0("to=", to))
  if (!is.null(limit)) q <- c(q, paste0("limit=", limit))
  url <- paste0("http://web.archive.org/cdx/search/cdx?", paste(q, collapse = "&"))
  r <- polite_get(url, hoard, ext = "json", force = force, timeout = 600)
  empty <- as.data.frame(setNames(replicate(length(fields), character(0), simplify = FALSE), fields), stringsAsFactors = FALSE)
  if (is.na(r$status) || r$status != 200L) stop("CDX query failed (status ", r$status, "): ", url, call. = FALSE)
  txt <- read_text_utf8(r$file)
  if (!nzchar(trimws(txt)) || trimws(txt) == "[]") return(empty)
  m <- jsonlite::fromJSON(txt, simplifyVector = TRUE)
  if (is.list(m)) m <- do.call(rbind, lapply(m, function(row) as.character(row)))
  if (is.null(dim(m)) || nrow(m) < 2) return(empty)
  out <- as.data.frame(m[-1, , drop = FALSE], stringsAsFactors = FALSE)
  names(out) <- m[1, ]
  out
}

#' The raw (unrewritten) capture of a URL at a timestamp, and the rewritten page with the archive's toolbar.
wayback_raw_url  <- function(timestamp, original) sprintf("http://web.archive.org/web/%sid_/%s", timestamp, original)
wayback_page_url <- function(timestamp, original) sprintf("http://web.archive.org/web/%s/%s", timestamp, original)
