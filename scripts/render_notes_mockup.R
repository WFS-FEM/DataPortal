# Static mockups of the notes box in the dashboard, for the placement decision (issue #5, step N7):
# the real cached panels of a month, the real key-information lines and the real notes lines, laid
# out with the app's CSS in each candidate placement, written as HTML and, with --chrome,
# screenshotted with headless Chrome. Run from the repository root:
#   Rscript scripts/render_notes_mockup.R <notes_dir> <yrmo>... [--out <dir>] [--chrome] [--placements a1,row,side] [--layouts portrait,landscape]
# Placements: a1 = inside the right column under the thumbnails (portrait) and beside the series
# (landscape); row = a full-width row under the grid; side = in the sidebar under the month control.
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
pos <- args[!grepl("^--", args) & !(seq_along(args) %in% (which(grepl("^--", args) & args %in% c("--out", "--placements", "--layouts")) + 1))]
if (length(pos) < 2) stop("Usage: Rscript scripts/render_notes_mockup.R <notes_dir> <yrmo>... [--out <dir>] [--chrome]", call. = FALSE)
notes_dir <- pos[1]; months <- pos[-1]
out <- opt("--out", "docs/issue5_redtide-reports/figures")
placements <- strsplit(opt("--placements", "a1,row,side"), ",")[[1]]
layouts <- strsplit(opt("--layouts", "portrait,landscape"), ",")[[1]]
for (f in sort(list.files("R", full.names = TRUE))) source(f)
source("config/products.R")
def <- products$redtide
def$notes <- notes_dir; def$panels <- unique(c(def$panels, "notes"))
product <- make_product(def, read_bundle(file.path("data", def$bundle)))
dir.create(out, showWarnings = FALSE, recursive = TRUE)
root <- normalizePath(".", winslash = "/")
file_url <- function(rel) paste0("file:///", normalizePath(file.path(root, rel), winslash = "/", mustWork = FALSE))
css <- paste(readLines("www/portal.css", warn = FALSE), collapse = "\n")
extra_css <- c(
  base = ".page { display: flex; gap: 12px; padding: 10px 14px; font-family: system-ui, Segoe UI, Arial, sans-serif; }
          .sidebar { flex: 0 0 330px; border-right: 1px solid #ddd; padding-right: 12px; }
          .sidebar .stub { color: #888; font-size: .85rem; border: 1px dashed #bbb; padding: .5rem; margin: .5rem 0 1rem 0; }
          .main { flex: 1 1 auto; min-width: 0; }
          .dash-notes { display: block; border: 1px solid #999; padding: .4rem .7rem; font-size: clamp(.75rem, 1.3vh, 1rem); line-height: 1.3; overflow: hidden; }
          .notes-title { font-weight: 700; margin-bottom: .15rem; }
          .notes-line { margin: 0; } .notes-links a { margin-right: .1rem; }",
  a1 = ".dash-side .dash-notes { flex: 0 1 auto; max-height: 46%; overflow-y: auto; }
        .dash-side .dash-thumbs { min-height: 28%; }
        .dash.landscape .dash-notes { grid-column: 2 / 4; grid-row: 4; overflow-y: auto; max-height: none; }",
  row = ".dash.portrait { grid-template-rows: 6.6fr 4.2fr 2.7fr auto; aspect-ratio: auto; height: calc(100vh - 150px); }
         .dash.portrait .dash-notes { grid-column: 1 / 6; grid-row: 4; }
         .dash.landscape { grid-template-rows: auto 1fr 1fr 0.8fr auto; }
         .dash.landscape .dash-notes { grid-column: 1 / 4; grid-row: 5; }",
  side = ".sidebar .dash-notes { margin-top: .6rem; font-size: .9rem; }")

img <- function(kind, m, cls = "panel-img") htmltools::tags$img(class = cls, src = file_url(cache_file(product, kind, m)), alt = m)
info_box <- function(m) {
  row <- product$summary[product$summary$yrmo == m, ]
  lines <- product$info(row, product)
  htmltools::div(class = "dash-info", lapply(lines, function(l) { at <- regexpr(": ", l, fixed = TRUE)
    htmltools::div(class = "info-line", htmltools::span(class = "info-key", substr(l, 1, at)), substr(l, at + 2, nchar(l))) }))
}
thumbs <- function(m) {
  vm <- product$viewer_months; i <- match(m, vm)
  htmltools::div(class = "dash-thumbs", htmltools::div(class = "thumb-grid", lapply(THUMB_SLOTS, function(k) {
    j <- i + k
    htmltools::div(class = "thumb", htmltools::div(class = "thumb-caption", sprintf("%d mo. %s", abs(k), if (k < 0) "prior" else "forward")),
                   if (!is.na(j) && j >= 1 && j <= length(vm)) img("thumb", vm[j], "thumb-img") else htmltools::tags$img(class = "thumb-img", src = BLANK_IMG))
  })))
}
notes_box <- function(m) htmltools::div(class = "dash-notes", htmltools::div(class = "notes-title", product$notes$meta$title_short %||% "Red tide reports"), lapply(notes_lines(product$notes, m), notes_line_tag))
dash <- function(m, layout, placement) {
  htmltools::div(class = paste("dash", layout),
    htmltools::div(class = "dash-map", img("main", m)),
    htmltools::div(class = "dash-side", info_box(m), thumbs(m), if (placement == "a1" && layout == "portrait") notes_box(m)),
    htmltools::div(class = "dash-hist", img("hist", m)),
    htmltools::div(class = "dash-dist", img("dist", m)),
    htmltools::div(class = "dash-samples", img("samples", m)),
    htmltools::div(class = "dash-series", htmltools::div(class = "series-wrap", htmltools::tags$img(class = "series-img", src = file_url(series_file(product, product$total_column))))),
    if (placement == "row" || (placement == "a1" && layout == "landscape")) notes_box(m))
}
page <- function(m, layout, placement) {
  htmltools::tags$html(htmltools::tags$head(htmltools::tags$meta(charset = "utf-8"), htmltools::tags$title(paste("mockup", m, placement, layout)),
                                            htmltools::tags$style(htmltools::HTML(paste(css, extra_css[["base"]], extra_css[[placement]], sep = "\n")))),
    htmltools::tags$body(htmltools::div(class = "page",
      htmltools::div(class = "sidebar", htmltools::div(class = "month-label", month_name(m)), htmltools::div(class = "stub", "month control: slider, year marks, step buttons, play speed, jump to year, time series metric"),
                     if (placement == "side") notes_box(m)),
      htmltools::div(class = "main", dash(m, layout, placement)))))
}
chrome <- "C:/Program Files/Google/Chrome/Application/chrome.exe"
sizes <- list(portrait = c(1500, 1400), landscape = c(2100, 1150))
for (m in months) for (pl in placements) for (lay in layouts) {
  stem <- sprintf("mockup_%s_%s_%s", pl, lay, m)
  html <- file.path(out, paste0(stem, ".html"))
  htmltools::save_html(page(m, lay, pl), html)
  cat("wrote", html, "\n")
  if (flag("--chrome") && file.exists(chrome)) {
    png <- normalizePath(file.path(out, paste0(stem, ".png")), winslash = "/", mustWork = FALSE)
    ud <- normalizePath(file.path(tempdir(), "chrome_mockup"), winslash = "/", mustWork = FALSE)
    system2(chrome, c("--headless=new", "--disable-gpu", "--hide-scrollbars", paste0("--user-data-dir=", ud), sprintf("--window-size=%d,%d", sizes[[lay]][1], sizes[[lay]][2]),
                      "--virtual-time-budget=4000", paste0("--screenshot=", png), file_url(html)), stdout = FALSE, stderr = FALSE)
    cat(if (file.exists(png)) "  screenshot" else "  NO screenshot", png, "\n")
  }
}
