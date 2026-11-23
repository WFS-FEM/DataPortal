# The exports (issue #2): the figures of the viewer as files. A month or a range of months as PNG,
# TIFF or JPG, the map alone or the one-page dashboard; a range arrives as one zip with a README. A
# range of years as one PDF, a page of twelve maps per year and a closing page with the attribution.
# export_spec() turns a request into a validated specification (what, which months or years, the format,
# the palette, the download's name, a line that says what it holds or why it cannot be made);
# export_run() writes it. A product with more than one palette (bundle schema 1.1) exports in the one
# the request names: the names of the default palette's files are unmarked, another palette marks them
# ("_red").
# This file is the only code that opens an export device or writes an export file; the drawings are
# R/plot_export.R and R/plot_dashboard.R. Nothing here reads or writes the pre-render cache, and the
# writer of the cached panels, render_png() (R/plot_map.R), is left as it is.

EXPORT_WHAT <- c("map", "dashboard", "pdf")                    # the map alone, the one-page dashboard, the year pages
EXPORT_FORMATS <- c(PNG = "png", TIFF = "tif", JPG = "jpg")   # the image formats: the label and the file extension
EXPORT_DPI <- c(300, 150)                                      # the resolutions offered, the default first
EXPORT_JPG_QUALITY <- 90
EXPORT_MAX_MONTHS <- c(map = 120, dashboard = 24)              # the months of one download unless the preset says otherwise

#' The formats this R can write: ragg writes all three; without it, the cairo devices R was built with.
export_formats <- function() {
  ragg <- requireNamespace("ragg", quietly = TRUE)
  can <- c(png = TRUE, tif = ragg || isTRUE(capabilities("tiff")), jpg = ragg || isTRUE(capabilities("jpeg")))
  EXPORT_FORMATS[unname(can[EXPORT_FORMATS])]
}

#' The label of a format: "PNG" for "png".
format_label <- function(format) names(EXPORT_FORMATS)[match(format, EXPORT_FORMATS)]

#' Write an image in one of the export formats with the current device settings: ragg when installed,
#' else cairo; TIFF with LZW compression, JPG at quality 90, a white background. Like render_png(), the
#' file is written beside its final name and renamed into place, and a failed drawing leaves nothing.
#' @param format "png", "tif" or "jpg".
#' @param width,height the device in pixels; res its resolution.
render_image <- function(file, format, width, height, res, expr) {
  if (!(format %in% EXPORT_FORMATS)) stop("Unknown image format: ", format, call. = FALSE)
  tmp <- paste0(file, ".part")
  if (requireNamespace("ragg", quietly = TRUE)) {
    switch(format,
      png = ragg::agg_png(tmp, width = width, height = height, res = res, background = "white"),
      tif = ragg::agg_tiff(tmp, width = width, height = height, res = res, background = "white", compression = "lzw"),
      jpg = ragg::agg_jpeg(tmp, width = width, height = height, res = res, background = "white", quality = EXPORT_JPG_QUALITY))
  } else {
    switch(format,
      png = grDevices::png(tmp, width = width, height = height, res = res, type = "cairo", bg = "white"),
      tif = grDevices::tiff(tmp, width = width, height = height, res = res, type = "cairo", bg = "white", compression = "lzw"),
      jpg = grDevices::jpeg(tmp, width = width, height = height, res = res, type = "cairo", bg = "white", quality = EXPORT_JPG_QUALITY))
  }
  err <- tryCatch({ force(expr); NULL }, error = function(e) e, finally = invisible(grDevices::dev.off()))
  if (!is.null(err)) { unlink(tmp); stop("Rendering failed: ", basename(file), " (", conditionMessage(err), ")", call. = FALSE) }
  if (file.exists(file)) unlink(file)
  if (!file.rename(tmp, file)) { unlink(tmp); stop("Could not write ", file, call. = FALSE) }
  invisible(file)
}

#' Write a PDF of pages of one size (inches) with the base PDF device: vector text, the maps as
#' embedded bitmaps, as the pipeline's PDFs. Written beside its final name and renamed into place; a
#' failed drawing leaves nothing.
render_pdf <- function(file, width, height, title, expr) {
  tmp <- paste0(file, ".part")
  grDevices::pdf(tmp, width = width, height = height, onefile = TRUE, title = title, paper = "special")
  err <- tryCatch({ force(expr); NULL }, error = function(e) e, finally = invisible(grDevices::dev.off()))
  if (!is.null(err)) { unlink(tmp); stop("Rendering failed: ", basename(file), " (", conditionMessage(err), ")", call. = FALSE) }
  if (file.exists(file)) unlink(file)
  if (!file.rename(tmp, file)) { unlink(tmp); stop("Could not write ", file, call. = FALSE) }
  invisible(file)
}

#' The limits of one download: the months of a range of maps and of dashboards (EXPORT_MAX_MONTHS),
#' or what the preset gives in site$export$max_months (a named vector or list: map, dashboard). The
#' year pages have no limit: the whole record is 42 pages.
export_limits <- function(site = NULL) {
  mm <- EXPORT_MAX_MONTHS
  given <- unlist(site$export$max_months)
  if (length(given)) { k <- intersect(names(given), names(mm)); mm[k] <- as.numeric(given[k]) }
  list(max_months = mm)
}

#' The width of an exported image in inches: the map at the style's export size (the main panel's
#' shape), the dashboard on its page.
export_width <- function(product, what) {
  if (identical(what, "map")) {
    sz <- product$style$sizes$export
    if (is.null(sz)) stop("The style has no export size (sizes$export)", call. = FALSE)
    sz$w / sz$res
  } else if (identical(what, "dashboard")) product$style$sizes$dashboard$w
  else stop("No image size for an export of \"", what, "\"", call. = FALSE)
}

#' The footer of an exported image, laid out for the image's width (footer_layout): the product's
#' footer lines as rows, their text size, and the strip's height, here a whole number of pixels at the
#' resolution, so the figure above the strip sits on whole pixels and renders as it does alone.
export_footer_layout <- function(product, what, dpi = EXPORT_DPI[1]) {
  f <- footer_layout(export_footer(product), export_width(product, what))
  if (!is.null(f)) f$inches <- round(f$inches * dpi) / dpi
  f
}

#' The device of an image export in pixels, list(w, h, res). The map: the style's export size at the
#' resolution asked, taller by the footer strip. The dashboard: its page (dashboard_inches), taller by
#' the reports row when the product has reports, and by the strip.
#' @param footer_in the height of the footer strip in inches.
export_size <- function(product, what, dpi = EXPORT_DPI[1], notes = FALSE, footer_in = 0) {
  w <- export_width(product, what)
  h <- if (identical(what, "map")) { sz <- product$style$sizes$export; sz$h / sz$res + footer_in }
       else dashboard_inches(product$style, notes = notes, footer_in = footer_in)[["h"]]
  list(w = round(w * dpi), h = round(h * dpi), res = dpi)
}

#' Does the dashboard of this product carry the reports row (the product has notes)?
export_has_notes <- function(product, what) identical(what, "dashboard") && !is.null(product$notes)

#' The mark of the palette in the names of an export: nothing for the product's default palette, so
#' those names stay as they are, "_red" for another, so two downloads of a month do not share a name.
palette_suffix <- function(product) if (is_alt_palette(product)) paste0("_", product$palette_name) else ""

#' The same for the line that says what a download holds: ", Red palette", nothing for the default.
palette_note <- function(product) if (is_alt_palette(product)) sprintf(", %s palette", palette_label(product, product$palette_name)) else ""

#' The specification of the year pages: a PDF of one page per year from `from` to `to`, and a closing page.
#' @param product the product in the palette of the pages (with_palette()).
#' @return as export_spec(), with `years` (one page each), `n` the number of year pages, `months` the
#'   months with a map in those years, and `size` the page in inches.
export_spec_pdf <- function(product, from, to = from) {
  bad <- function(...) list(ok = FALSE, message = sprintf(...), what = "pdf")
  vm <- product$viewer_months
  yrs <- sort(unique(as.integer(substr(vm, 1, 4))))
  record <- sprintf("the record runs from %d to %d", yrs[1], yrs[length(yrs)])
  year_of <- function(x) if (length(x) == 1 && grepl("^[0-9]{4}$", x)) as.integer(x) else NA_integer_
  y1 <- year_of(from); y2 <- year_of(to)
  if (!(y1 %in% yrs)) return(bad("No maps for the first year (%s): %s", paste(from, collapse = " "), record))
  if (!(y2 %in% yrs)) return(bad("No maps for the last year (%s): %s", paste(to, collapse = " "), record))
  if (y2 < y1) return(bad("The last year (%d) is before the first (%d)", y2, y1))
  years <- yrs[yrs >= y1 & yrs <= y2]; n <- length(years)
  sfx <- palette_suffix(product)
  name <- if (n > 1) sprintf("%s_maps_%d-%d%s.pdf", product$id, y1, y2, sfx) else sprintf("%s_maps_%d%s.pdf", product$id, y1, sfx)
  label <- sprintf("1 PDF file: the maps of %s, twelve months a page, %s and a closing page, US letter%s",
                   if (n > 1) sprintf("%d to %d", y1, y2) else y1, if (n > 1) sprintf("%s year pages", fmt_n(n)) else "1 year page", palette_note(product))
  list(ok = TRUE, message = "", what = "pdf", format = "pdf", palette = product$palette_name,
       years = years, months = vm[as.integer(substr(vm, 1, 4)) %in% years], n = n,
       zip = FALSE, files = name, name = name, size = list(w = YEAR_PAGE$w, h = YEAR_PAGE$h), footer = year_page_footer(product), label = label)
}

#' The specification of an export request, validated against the product and the limits. Nothing is
#' drawn. A request that cannot be made comes back with ok = FALSE and the reason in `message`.
#' @param what    "map" (the map alone), "dashboard" (the one-page dashboard) or "pdf" (the year pages).
#' @param format  "png", "tif" or "jpg" (the images).
#' @param from,to the first and the last month (yrmo); one month when they are equal. The year pages:
#'   the first and the last year.
#' @param dpi     the resolution of the images, 72 to 600.
#' @param limits  export_limits(site).
#' @param palette the name of one of the product's palettes (palette_names()), or NULL: the palette the
#'   product object carries, its default unless it came from with_palette().
#' @return list(ok, message, what, format, palette, dpi, months, n, zip, files, name, size, footer,
#'   label): the palette's name, the months, whether the download is a zip, the image names, the
#'   download's name, the device size, the footer as laid out for the figure, and a line that says what
#'   the download holds.
export_spec <- function(product, what, format = "png", from, to = from, dpi = EXPORT_DPI[1], limits = export_limits(), palette = NULL) {
  bad <- function(...) list(ok = FALSE, message = sprintf(...), what = what)
  if (length(what) != 1 || !(what %in% EXPORT_WHAT)) return(bad("Unknown export: %s", paste(what, collapse = " ")))
  if (!is.null(palette)) {
    pals <- palette_names(product)
    if (length(palette) != 1 || !(palette %in% pals)) return(bad("No palette \"%s\" for %s (available: %s)", paste(palette, collapse = " "), product$name, paste(pals, collapse = ", ")))
    product <- with_palette(product, palette)
  }
  if (identical(what, "pdf")) return(export_spec_pdf(product, from, to))
  fmts <- export_formats()
  if (length(format) != 1 || !(format %in% fmts)) return(bad("The format \"%s\" is not available here (available: %s)", paste(format, collapse = " "), paste(names(fmts), collapse = ", ")))
  dpi <- suppressWarnings(as.numeric(dpi))
  if (length(dpi) != 1 || is.na(dpi) || dpi < 72 || dpi > 600) return(bad("The resolution must be between 72 and 600 dpi"))
  vm <- product$viewer_months
  record <- sprintf("the record runs from %s to %s", month_short(vm[1]), month_short(vm[length(vm)]))
  i <- match(from, vm); j <- match(to, vm)
  if (length(i) != 1 || is.na(i)) return(bad("No map for the first month (%s): %s", paste(from, collapse = " "), record))
  if (length(j) != 1 || is.na(j)) return(bad("No map for the last month (%s): %s", paste(to, collapse = " "), record))
  if (j < i) return(bad("The last month (%s) is before the first (%s)", month_short(to), month_short(from)))
  months <- vm[i:j]; n <- length(months)
  cap <- limits$max_months[[what]]
  if (n > cap) return(bad("%s months asked; a download of %ss holds at most %s months", fmt_n(n), what, fmt_n(cap)))
  sfx <- palette_suffix(product)
  files <- sprintf("%s_%s_%s%s.%s", product$id, what, months, sfx, format)
  zip <- n > 1
  footer <- export_footer_layout(product, what, dpi)
  size <- export_size(product, what, dpi, notes = export_has_notes(product, what), footer_in = footer_inches(footer))
  dims <- sprintf("%s x %s px at %s dpi", fmt_n(size$w), fmt_n(size$h), dpi)
  label <- if (zip) sprintf("%s %s files in one zip: the %ss of %s to %s, %s", fmt_n(n), format_label(format), what, month_short(months[1]), month_short(months[n]), dims)
           else sprintf("1 %s file: the %s of %s, %s", format_label(format), what, month_name(months), dims)
  list(ok = TRUE, message = "", what = what, format = format, palette = product$palette_name, dpi = dpi, months = months, n = n, zip = zip, files = files,
       name = if (zip) sprintf("%s_%s_%s-%s%s_%s.zip", product$id, what, months[1], months[n], sfx, format) else files,
       size = size, footer = footer, label = paste0(label, palette_note(product)))
}

#' The README.txt of a zip: what it holds, the footer of the figures (who made the maps, the data
#' line, the funding) with the bundle and its schema and, for a product with more than one palette,
#' the palette of the figures, the file list and the attribution (the text of ATTRIBUTION.md, with the
#' reports paragraph when the dashboards show the reports).
#' @param product the product in the palette of the figures.
#' @param root the portal root (ATTRIBUTION.md).
export_readme <- function(product, spec, root = ".", date = Sys.Date()) {
  attribution <- attribution_text(root, reports = export_has_notes(product, spec$what), urls = TRUE)
  wrap <- function(x) unlist(lapply(x, strwrap, width = 100))
  c(sprintf("%s: exported figures", product$name), "",
    spec$label,
    sprintf("Exported %s.", format(date, "%Y-%m-%d")), "",
    "Provenance", wrap(export_footer(product)), bundle_line(product), palette_line(product), "",
    "Files", paste0("  ", spec$files), "",
    "Attribution", unlist(lapply(attribution, function(p) c(strwrap(p, width = 100), ""))))
}

#' Write lines with LF endings, UTF-8, on every platform.
write_lines_lf <- function(lines, file) {
  con <- file(file, open = "wb"); on.exit(close(con))
  writeLines(enc2utf8(lines), con, sep = "\n", useBytes = TRUE)
}

#' Write an export to `file`: one image, a zip of the images of a range with README.txt, or the PDF
#' of the year pages with its closing page. Every figure and every page carries the footer of the
#' product (who made the maps, the data line, the funding). The images of a range are drawn into a
#' temporary folder that is removed afterwards.
#' @param product  the product, in any of its palettes: the figures are drawn in the palette of the spec.
#' @param spec     an export_spec() with ok = TRUE.
#' @param file     the file to write (the download handler's path, or the script's).
#' @param root     the portal root (ATTRIBUTION.md).
#' @param progress a function(i, n) called after each month (each year of the year pages), or NULL.
export_run <- function(product, spec, file, root = ".", progress = NULL) {
  if (!isTRUE(spec$ok)) stop("The export cannot be made: ", spec$message, call. = FALSE)
  product <- with_palette(product, spec$palette)   # the palette the request named
  footer <- spec$footer
  notes <- export_has_notes(product, spec$what)
  sz <- spec$size
  tick <- function(i) if (is.function(progress)) progress(i, spec$n)
  if (identical(spec$what, "pdf")) {
    attribution <- attribution_text(root, reports = FALSE)   # read before the device opens: the pages show no reports
    span <- if (spec$n > 1) sprintf("%d to %d", spec$years[1], spec$years[spec$n]) else spec$years
    render_pdf(file, sz$w, sz$h, title = sprintf("%s, %s", product$name, span), {
      for (i in seq_len(spec$n)) { draw_year_page(product, spec$years[i], footer); tick(i) }
      draw_closing_page(product, attribution, footer)
    })
    return(invisible(file))
  }
  one <- function(m, f) render_image(f, spec$format, sz$w, sz$h, sz$res,
    if (identical(spec$what, "map")) draw_export_map(product, m, footer) else draw_dashboard(product, m, notes = notes, footer = footer))
  if (!spec$zip) { one(spec$months, file); tick(1); return(invisible(file)) }
  if (!requireNamespace("zip", quietly = TRUE)) stop("A range of months needs the zip package: install.packages(\"zip\")", call. = FALSE)
  dir <- tempfile("export_"); dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  for (i in seq_len(spec$n)) { one(spec$months[i], file.path(dir, spec$files[i])); tick(i) }
  write_lines_lf(export_readme(product, spec, root), file.path(dir, "README.txt"))
  file <- normalizePath(file, winslash = "/", mustWork = FALSE)
  if (file.exists(file)) unlink(file)
  zip::zip(file, files = c(spec$files, "README.txt"), root = dir, mode = "mirror")
  invisible(file)
}
