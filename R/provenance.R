# The provenance of a product's data and the credit of the maps, as every export prints them (issue
# #2). The footer of an exported figure is three lines (wording: Holden, 19 Nov 2026): who made the
# maps, the data line (the commit the bundle was fetched at, the build date, the sample end date, the
# sources) and the funding. The fixed wording is the product's own (product_def(credit = ),
# config/products.R); the facts come from the bundle. The full attribution has one source, the quoted
# paragraphs of ATTRIBUTION.md.

#' The facts behind a product's data: its name, the producing repository, the commit the bundle was
#' fetched at (seven characters; NULL for a local copy without a fetch record), the build date, the
#' sample end date (NULL without samples) and the schema version.
provenance_fields <- function(product) {
  s <- product$source
  day <- function(x) if (is.null(x)) NULL else substr(x, 1, 10)
  list(name = product$name, repo = product$origin$repo, bundle_id = product$bundle_id,
       commit = if (is.null(s$fetched_commit)) NULL else substr(s$fetched_commit, 1, 7),
       built = day(s$built_at), samples_to = s$samples_to, schema = s$schema_version)
}

#' The data line of an export, its parts separated by " | ": the repository and the commit, the build
#' date, the samples with their end date, then the sources the product's credit names.
#' "Data: WFS-FEM/RedTideMaps @ 537e38d | maps built 2026-11-18 | FWC FWRI red tide samples through 2026-10-21 | NOAA satellite imagery | ..."
provenance_line <- function(product) {
  f <- provenance_fields(product); cr <- product$credit
  parts <- c(sprintf("Data: %s @ %s", f$repo, if (is.null(f$commit)) "local copy" else f$commit),
             if (!is.null(f$built)) sprintf("maps built %s", f$built),
             if (!is.null(f$samples_to)) sprintf("%s through %s", if (is.null(cr$samples)) "samples" else cr$samples, f$samples_to),
             cr$sources)
  paste(parts, collapse = " | ")
}

#' The bundle behind an export, for the texts that have room for it (the README of a zip, the closing
#' page of a PDF): "Bundle redtide_5min, schema 1.0."
bundle_line <- function(product) {
  f <- provenance_fields(product)
  sprintf("Bundle %s, schema %s.", f$bundle_id, f$schema)
}

#' The palette of an export, for the same texts: "Map palette: Red." for a product with more than one
#' palette (the label of the app's toggle), nothing for a product with one.
palette_line <- function(product) {
  if (length(palette_names(product)) < 2) return(NULL)
  sprintf("Map palette: %s.", palette_label(product, product$palette_name))
}

#' The footer of an export, one string per line: who made the maps (the credit's `by`), the data line,
#' the funding (the credit's `funding`). A product without a credit has the data line alone.
export_footer <- function(product) c(product$credit$by, provenance_line(product), product$credit$funding)

#' The attribution as plain text: the quoted paragraphs of ATTRIBUTION.md (the lines that begin with
#' "> "), one string each, the markdown marks removed. A link keeps its text; with urls = TRUE a web
#' link keeps its address after the text, in parentheses (the README of a zip).
#' @param root    the portal root (the folder that holds ATTRIBUTION.md).
#' @param reports keep the paragraph on the red tide status reports (for an export that shows them).
attribution_text <- function(root = ".", reports = TRUE, urls = FALSE) {
  f <- file.path(root, "ATTRIBUTION.md")
  if (!file.exists(f)) stop("No ATTRIBUTION.md under ", root, call. = FALSE)
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  x <- sub("^> ", "", x[grepl("^> ", x)])
  x <- if (urls) gsub("\\[([^]]+)\\]\\((https?://[^)]+)\\)", "\\1 (\\2)", x) else x
  x <- gsub("\\[([^]]+)\\]\\([^)]+\\)", "\\1", x)   # the remaining links: the text alone
  x <- gsub("*", "", x, fixed = TRUE)               # emphasis
  x <- trimws(x)
  if (!reports) x <- x[!grepl("^Red tide status reports", x)]
  x
}
