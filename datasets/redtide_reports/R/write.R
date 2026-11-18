# Writers and digests of the redtide_reports dataset. These are copies of the WFS-Portal helpers
# (R/fetch.R: md5_lf, write_json_lf) so that this folder stands alone; keep them in step by hand.

#' Write a data frame as CSV through a binary connection: UTF-8, LF line ends, a header row, NA
#' written as NA, no row names, character fields quoted. With bom, a UTF-8 byte-order mark opens the
#' file: only for the review tables read in Excel (which takes a file without one for Windows-1252);
#' the data folder never carries one (the notes contract).
write_csv_lf <- function(x, file, bom = FALSE) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  con <- file(file, open = "wb", encoding = "UTF-8")
  on.exit(close(con))
  if (bom) writeBin(as.raw(c(0xef, 0xbb, 0xbf)), con)
  utils::write.csv(x, con, row.names = FALSE, na = "NA", eol = "\n")
  invisible(file)
}

#' Read a CSV written by write_csv_lf: every column as character unless told otherwise (a byte-order
#' mark, if any, stripped).
read_csv_chr <- function(file, ...) {
  utils::read.csv(file, stringsAsFactors = FALSE, colClasses = "character", na.strings = "NA", encoding = "UTF-8",
                  fileEncoding = "UTF-8-BOM", check.names = FALSE, ...)
}

#' Write a list as pretty JSON through a binary connection (LF line ends, UTF-8).
write_json_lf <- function(x, file) {
  txt <- jsonlite::toJSON(x, auto_unbox = TRUE, pretty = TRUE, digits = NA, null = "null", na = "null")
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  con <- file(file, open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(as.character(txt)), con, sep = "\n", useBytes = TRUE)
  invisible(file)
}

#' Write lines of text through a binary connection (LF line ends, UTF-8, no byte-order mark).
write_text_lf <- function(lines, file) {
  dir.create(dirname(file), showWarnings = FALSE, recursive = TRUE)
  con <- file(file, open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(lines), con, sep = "\n", useBytes = TRUE)
  invisible(file)
}

#' Read a text file written by write_text_lf as one UTF-8 string (LF joins).
read_text_utf8 <- function(file) {
  raw <- readBin(file, what = "raw", n = file.info(file)$size)
  s <- rawToChar(raw[raw != as.raw(13L)])
  Encoding(s) <- "UTF-8"
  s
}

#' md5 and byte count of each file's content with every carriage return byte removed: the same value
#' on an LF checkout, a CRLF working tree and a raw download (the manifest hashes LF bytes).
md5_lf <- function(files) {
  tmp <- tempfile("md5lf_")
  on.exit(unlink(tmp))
  out <- data.frame(bytes = integer(length(files)), md5 = character(length(files)), stringsAsFactors = FALSE)
  for (i in seq_along(files)) {
    raw <- readBin(files[i], what = "raw", n = file.info(files[i])$size)
    raw <- raw[raw != as.raw(13L)]
    writeBin(raw, tmp)
    out$bytes[i] <- length(raw)
    out$md5[i]   <- unname(tools::md5sum(tmp))
  }
  out
}

#' sha256 of a file's bytes, and of a string's UTF-8 bytes.
sha256_file <- function(file) digest::digest(file, algo = "sha256", file = TRUE)
sha256_string <- function(s) digest::digest(enc2utf8(s), algo = "sha256", serialize = FALSE)

#' Write the manifest of a folder: every file but the manifest itself, LF md5s, radix order of the paths.
make_manifest <- function(dir, exclude = c("manifest.csv", "FETCH.json")) {
  files <- setdiff(list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE), exclude)
  files <- files[order(files, method = "radix")]
  m <- md5_lf(file.path(dir, files))
  out <- data.frame(file = files, bytes = m$bytes, md5 = m$md5, stringsAsFactors = FALSE)
  write_csv_lf(out, file.path(dir, "manifest.csv"))
  invisible(out)
}

#' An ISO 8601 UTC timestamp of now, to the second.
now_iso <- function() format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
