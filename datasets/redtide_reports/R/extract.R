# Text extraction: HTML to plain text (xml2) and PDF to plain text (pdftools). The stored text of a
# report is what the parsers read and what the dataset quotes, so the extraction is conservative:
# scripts, styles and navigation dropped, block elements ending lines, entities decoded, whitespace
# collapsed, the page's own charset honored, nothing else changed.

EXTRACTOR_VERSION <- "1"

#' The charset a fetched HTML document declares (the HTTP header first, then <meta>), else NA.
html_charset <- function(raw, content_type = "") {
  ct <- regmatches(content_type, regexpr("charset=([A-Za-z0-9._-]+)", content_type))
  if (length(ct)) return(toupper(sub("charset=", "", ct)))
  head <- rawToChar(raw[seq_len(min(length(raw), 6000L))][raw[seq_len(min(length(raw), 6000L))] != as.raw(0L)])
  m <- regmatches(head, regexpr("charset=[\"']?([A-Za-z0-9._-]+)", head, ignore.case = TRUE))
  if (length(m)) return(toupper(sub("charset=[\"']?", "", m, ignore.case = TRUE)))
  NA_character_
}

#' Decode HTML bytes to a UTF-8 string: the declared charset, else UTF-8 when valid, else cp1252.
html_decode <- function(raw, content_type = "") {
  cs <- html_charset(raw, content_type)
  s <- rawToChar(raw[raw != as.raw(0L)])
  try_iconv <- function(from) { out <- iconv(s, from = from, to = "UTF-8", sub = NA); if (is.na(out)) NULL else out }
  if (!is.na(cs)) {
    cs2 <- if (cs %in% c("ISO-8859-1", "LATIN1", "WINDOWS-1252", "CP1252", "ISO8859-1")) "WINDOWS-1252" else cs
    out <- tryCatch(try_iconv(cs2), error = function(e) NULL)
    if (!is.null(out)) return(list(text = out, charset = cs))
  }
  Encoding(s) <- "UTF-8"
  if (validUTF8(s)) return(list(text = s, charset = if (is.na(cs)) "UTF-8 (assumed)" else cs))
  out <- iconv(s, from = "WINDOWS-1252", to = "UTF-8", sub = "")
  list(text = out, charset = "WINDOWS-1252 (fallback)")
}

#' The elements that end a line of text when the HTML is flattened.
BLOCK_TAGS <- c("p", "div", "br", "li", "ul", "ol", "h1", "h2", "h3", "h4", "h5", "h6", "tr", "table", "td", "th",
                "blockquote", "pre", "section", "article", "header", "footer", "hr", "dt", "dd", "dl", "center", "font")

#' Flatten an HTML string to plain text.
#' @param drop   XPath of nodes removed before flattening (scripts, styles, navigation, the archive's toolbar).
#' @param root   XPath of the node to flatten (NULL: the whole body, or the document when there is no body).
#' @return one string: lines separated by "\n", each line's whitespace collapsed, at most one blank line in a row.
html_to_text <- function(html, root = NULL, drop = c("//script", "//style", "//noscript", "//nav", "//iframe", "//*[@id='wm-ipp-base']", "//*[@id='wm-ipp']", "//comment()")) {
  # the source's own line breaks are whitespace (old pages wrap paragraphs in the HTML); only block
  # elements end a line, marked with a paragraph separator the text cannot contain
  html <- gsub("[\r\n\t]+", " ", html)
  doc <- tryCatch(xml2::read_html(html, options = c("RECOVER", "NOERROR", "NOBLANKS")), error = function(e) NULL)
  if (is.null(doc)) return(html_to_text_regex(html))   # libxml2 refuses a few archived pages ("Memory allocation failed"): the plain stripper then
  for (xp in drop) { nodes <- xml2::xml_find_all(doc, xp); if (length(nodes)) xml2::xml_remove(nodes) }
  node <- if (!is.null(root)) xml2::xml_find_first(doc, root) else xml2::xml_find_first(doc, "//body")
  if (inherits(node, "xml_missing")) node <- doc
  for (tag in BLOCK_TAGS) {
    for (n in xml2::xml_find_all(node, paste0(".//", tag))) xml2::xml_add_sibling(n, "x-nl", " ", .where = "after")
  }
  txt <- xml2::xml_text(node)
  txt <- gsub(" ", " ", txt, fixed = TRUE)
  lines <- strsplit(txt, " ", fixed = TRUE)[[1]]
  lines <- gsub("\\s+", " ", lines)
  lines <- trimws(lines)
  keep <- !(lines == "" & c(TRUE, lines[-length(lines)] == ""))
  lines <- lines[keep]
  lines <- lines[!(seq_along(lines) == 1 & lines == "")]
  paste(lines, collapse = "\n")
}

#' A plain tag stripper for the pages libxml2 refuses: scripts, styles, comments and the archive's
#' toolbar removed, block elements ending lines, the common entities decoded. The result is the same
#' kind of text as html_to_text's, a little rougher; the sidecar's extractor field names it.
html_to_text_regex <- function(html) {
  s <- gsub("(?is)<(script|style|noscript|svg|iframe)[^>]*>.*?</\\1>", " ", html, perl = TRUE)
  s <- gsub("(?is)<!--.*?-->", " ", s, perl = TRUE)
  s <- gsub("(?is)<div id=\"wm-ipp-base\".*?<!-- END WAYBACK TOOLBAR INSERT -->", " ", s, perl = TRUE)
  s <- gsub(paste0("(?i)</?(", paste(BLOCK_TAGS, collapse = "|"), ")\\b[^>]*>"), " ", s, perl = TRUE)
  s <- gsub("<[^>]+>", " ", s, perl = TRUE)
  ents <- c("&amp;" = "&", "&lt;" = "<", "&gt;" = ">", "&quot;" = "\"", "&#39;" = "'", "&apos;" = "'", "&nbsp;" = " ", "&ndash;" = "–", "&mdash;" = "—",
            "&rsquo;" = "’", "&lsquo;" = "‘", "&rdquo;" = "”", "&ldquo;" = "“", "&hellip;" = "…", "&deg;" = "°", "&micro;" = "µ")
  for (e in names(ents)) s <- gsub(e, ents[[e]], s, fixed = TRUE)
  s <- gsub("&#x([0-9A-Fa-f]+);", "\\1", s, perl = TRUE)   # the hexadecimal forms are rare in these pages; left as their code
  nums <- unique(regmatches(s, gregexpr("&#[0-9]+;", s))[[1]])
  for (n in nums) s <- gsub(n, intToUtf8(as.integer(gsub("[^0-9]", "", n))), s, fixed = TRUE)
  s <- gsub(" ", " ", s, fixed = TRUE)
  lines <- trimws(gsub("\\s+", " ", strsplit(s, " ", fixed = TRUE)[[1]]))
  keep <- !(lines == "" & c(TRUE, lines[-length(lines)] == ""))
  lines <- lines[keep]
  lines <- lines[!(seq_along(lines) == 1 & lines == "")]
  paste(lines, collapse = "\n")
}

#' The text of a PDF: pages joined with a form-feed line, each page's whitespace collapsed per line.
pdf_to_text <- function(file) {
  pages <- tryCatch(pdftools::pdf_text(file), error = function(e) character(0))
  if (!length(pages)) return("")
  pages <- vapply(pages, function(p) {
    lines <- strsplit(p, "\n", fixed = TRUE)[[1]]
    lines <- trimws(gsub("\\s+", " ", lines))
    paste(lines[nzchar(lines)], collapse = "\n")
  }, character(1))
  paste(pages, collapse = "\n\f\n")
}

#' Column-aware text of a PDF: the NOAA bulletins set a header column, a text column and an agency
#' name rotated down the left margin, which pdf_text interleaves line by line. Here the rotated
#' letters are dropped, words are grouped into lines, lines split into segments at wide gaps, the
#' segment starts clustered into columns, and each page read column by column.
#' @param line_tol  points of y within which words share a line.
#' @param seg_gap   a horizontal gap (points) wider than this starts a new segment on a line.
#' @param col_gap   segment starts farther apart than this belong to different columns.
pdf_to_text_columns <- function(file, line_tol = 3, seg_gap = 40, col_gap = 80) {
  pages <- tryCatch(pdftools::pdf_data(file), error = function(e) list())
  if (!length(pages)) return("")
  out <- character(length(pages))
  for (p in seq_along(pages)) {
    d <- pages[[p]]
    if (!nrow(d)) next
    d <- d[!(nchar(d$text) <= 1 & d$x < 100), , drop = FALSE]
    if (!nrow(d)) next
    d <- d[order(d$y, d$x), ]
    line_id <- cumsum(c(TRUE, diff(d$y) > line_tol))
    segs <- vector("list", 0)
    for (l in unique(line_id)) {
      w <- d[line_id == l, , drop = FALSE]; w <- w[order(w$x), , drop = FALSE]
      gap <- c(0, w$x[-1] - (w$x[-nrow(w)] + w$width[-nrow(w)]))
      seg_id <- cumsum(gap > seg_gap)
      for (s in unique(seg_id)) {
        ww <- w[seg_id == s, , drop = FALSE]
        segs[[length(segs) + 1]] <- data.frame(x = ww$x[1], y = mean(ww$y), text = paste(ww$text, collapse = " "), stringsAsFactors = FALSE)
      }
    }
    segs <- do.call(rbind, segs)
    xs <- sort(unique(round(segs$x)))
    col_break <- xs[c(FALSE, diff(xs) > col_gap)]
    segs$col <- findInterval(segs$x, c(-Inf, col_break))
    segs <- segs[order(segs$col, segs$y, segs$x), ]
    txt <- unlist(lapply(split(segs, segs$col), function(s) c(trimws(gsub("\\s+", " ", s$text)), "")))
    out[p] <- paste(txt, collapse = "\n")
  }
  paste(out, collapse = "\n\f\n")
}

#' Strip the subscriber boilerplate of a GovDelivery bulletin page (everything from the footer's
#' "Questions? Contact Us" or "Manage Subscriptions" line on, and the "view it as a web page" line).
strip_govdelivery_boilerplate <- function(text) {
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  cut <- grep("^(Questions\\? Contact Us|Manage Subscriptions|Update your subscriptions|SUBSCRIBER SERVICES|Powered by|STAY CONNECTED)", lines, ignore.case = TRUE)
  if (length(cut)) lines <- lines[seq_len(min(cut) - 1)]
  lines <- lines[!grepl("^(Having trouble viewing this email\\?|View (it )?as a web ?page|Bookmark and Share)", lines, ignore.case = TRUE)]
  paste(lines, collapse = "\n")
}
