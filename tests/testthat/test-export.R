# The exports (issue #2) on the fixture product: the footer lines and the attribution, the footer's
# layout, the request specification and its limits, the three image formats, the map and the dashboard
# with their footer strip, the dashboard's reports row, a range of months as a zip with its README,
# the year pages as a PDF.
# The look is judged by eye (docs/issue2_part2-exports/figures); here the files, their sizes, their
# names and their text.
signature_of <- function(file, n = 4) as.integer(readBin(file, "raw", n))
png_size <- function(file) dim(png::readPNG(file))[2:1]   # width, height
export_tmp <- function(name) { d <- file.path(tempdir(), name); unlink(d, recursive = TRUE); dir.create(d); d }
one_row <- FOOTER_PITCH * FOOTER_CEX   # the height of a footer row at the full text size, in inches

# The fixture product with the fixture notes folder (the reports row of the dashboard) and a credit.
mini_credit <- list(by = "Made by A and B.", samples = "Toy samples", sources = c("One", "Two"), funding = "Supported by C.")
notes_product <- function(credit = NULL) {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = c("map", "series", "bands", "samples", "thumbs", "info", "notes"),
                     style_file = "config/style/redtide.json", info = "info_lines_redtide",
                     notes = "tests/testthat/fixtures/mini_notes", credit = credit)
  make_product(def, read_bundle(fixture_dir), root = portal_root)
}

test_that("the data line carries the commit, the build date and the sample date, as the app's footer does, and the footer the credit's wording", {
  p <- mini_product()
  expect_equal(provenance_line(p), "Data: none/none @ local copy | maps built 2024-03-01 | samples through 2024-02-28")
  expect_equal(bundle_line(p), sprintf("Bundle %s, schema 1.0.", p$bundle_id))
  q <- p; q$source$fetched_commit <- "0123456789abcdef0123456789abcdef01234567"; q$origin$repo <- "WFS-FEM/RedTideMaps"
  line <- provenance_line(q)
  expect_match(line, "Data: WFS-FEM/RedTideMaps @ 0123456 | ", fixed = TRUE)
  f <- provenance_fields(q)
  html <- gsub("[[:space:]]+", " ", as.character(htmltools::renderTags(footer_ui(list(q)))$html))
  for (fact in c(f$commit, f$built, f$samples_to)) {
    expect_match(line, fact, fixed = TRUE)
    expect_match(html, fact, fixed = TRUE)   # the app's footer shows the same facts
  }
  expect_match(html, sprintf("schema %s", f$schema), fixed = TRUE)   # the schema: the app's footer and the texts with room for it
  expect_match(bundle_line(q), sprintf("schema %s", f$schema), fixed = TRUE)
  q$source$samples_to <- NULL
  expect_false(grepl("samples", provenance_line(q)))
  expect_equal(export_footer(p), provenance_line(p))   # no credit: the data line alone
  pc <- notes_product(credit = mini_credit)
  expect_equal(provenance_line(pc), "Data: none/none @ local copy | maps built 2024-03-01 | Toy samples through 2024-02-28 | One | Two")
  expect_equal(export_footer(pc), c("Made by A and B.", provenance_line(pc), "Supported by C."))
})

test_that("a product takes the wording of its footer as a credit, and the red tide product has the approved one", {
  expect_null(mini_product()$credit)
  expect_equal(notes_product(credit = mini_credit)$credit, mini_credit)
  def <- function(credit) product_def(id = "x", name = "X", bundle = "b", layer = "l", source = list(repo = "r", path = "p", branch = "b"), panels = "map", style_file = "s", info = "i", credit = credit)
  expect_error(def("A credit."), "credit must be a list with fields among by, samples, sources, funding")
  expect_error(def(list(by = "A", thanks = "B")), "credit must be a list with fields among")
  expect_error(def(list(by = "")), "credit\\$by must be one non-empty string")
  expect_error(def(list(sources = c("a", ""))), "credit\\$sources must be non-empty strings")
  expect_equal(def(list(funding = "F."))$credit, list(funding = "F."))
  env <- new.env(); sys.source(file.path(portal_root, "config", "products.R"), envir = env)
  cr <- env$products$redtide$credit
  expect_equal(cr$by, "Chagaris, Harris, Vilas, Yao, Hu, et al., West Florida Shelf Fisheries Ecosystem Modeling (WFS-FEM) Project")
  expect_equal(cr$samples, "FWC FWRI red tide samples")
  expect_equal(cr$sources, c("NOAA satellite imagery", "USF Optical Oceanography satellite processing and analysis", "UF Fisheries Ecosystem Modeling Lab spatial analysis and map products"))
  expect_match(cr$funding, "^Supported by the NOAA RESTORE Science Program, NA23NOS4510303, Operationalizing the West Florida Shelf ecosystem model .* reef fish$")
})

test_that("a long line breaks between its parts, else between words", {
  width <- function(x) nchar(x)   # one unit per character
  expect_equal(wrap_measured("a | bb | ccc", 20, width), "a | bb | ccc")
  expect_equal(wrap_measured("aaaa | bbbb | cccc", 13, width), c("aaaa | bbbb |", "cccc"))
  expect_equal(wrap_measured("aaaa | bbbb | cccc", 8, width), c("aaaa |", "bbbb |", "cccc"))
  expect_equal(wrap_measured("one two three four", 9, width), c("one two", "three", "four"))
  expect_equal(wrap_measured("part one is long | b", 10, width), c("part one", "is long |", "b"))   # a part too long by itself breaks between words
  expect_equal(wrap_measured("unbreakable", 5, width), "unbreakable")
})

test_that("a footer is laid out for the width of its figure: one text size, shrunk to a floor, then wrapped", {
  expect_null(footer_layout(NULL, 8))
  short <- footer_layout(c("One line.", "Another."), 8)
  expect_equal(short, list(rows = c("One line.", "Another."), cex = FOOTER_CEX, inches = 2 * one_row))
  long <- paste(sprintf("part %02d of the data line", 1:14), collapse = " | ")
  grDevices::pdf(NULL); plot.new()
  natural <- strwidth(long, units = "inches", cex = 10) / 10 * FOOTER_CEX / (1 - 2 * FOOTER_SIDE)   # the figure width at which the line just fits at the full size
  here <- grDevices::dev.cur()
  wide <- footer_layout(c("Short.", long), natural * 1.01)
  expect_equal(wide$rows, c("Short.", long)); expect_equal(wide$cex, FOOTER_CEX)
  mid <- footer_layout(c("Short.", long), natural * 0.9)   # narrower: the text shrinks, nothing wraps
  expect_equal(mid$rows, c("Short.", long)); expect_equal(mid$cex, 0.9 * FOOTER_CEX)
  expect_equal(mid$inches, 2 * FOOTER_PITCH * mid$cex)     # the rows keep their proportion to the text
  narrow <- footer_layout(c("Short.", long), natural * 0.4)   # under the floor: the long line wraps between its parts
  expect_equal(narrow$cex, FOOTER_CEX_MIN)
  expect_gt(length(narrow$rows), 2)
  expect_equal(narrow$rows[1], "Short.")
  expect_true(all(grepl(" \\|$", narrow$rows[2:(length(narrow$rows) - 1)])))
  expect_equal(paste(narrow$rows[-1], collapse = " "), long)
  expect_equal(narrow$inches, length(narrow$rows) * FOOTER_PITCH * FOOTER_CEX_MIN)
  expect_equal(grDevices::dev.cur(), here)   # the measuring device is closed and the open device is current again
  grDevices::dev.off()
  # plain lines stand for a footer at the full size
  expect_equal(as_footer(c("a", "b")), list(rows = c("a", "b"), cex = FOOTER_CEX, inches = 2 * one_row))
  expect_null(as_footer(NULL)); expect_equal(footer_inches(NULL), 0); expect_equal(footer_inches(mid), mid$inches)
})

test_that("the attribution is the quoted text of ATTRIBUTION.md without its markdown", {
  a <- attribution_text(portal_root)
  expect_length(a, 2)
  expect_match(a[1], "^The red tide maps are produced by the WFS-FEM/RedTideMaps pipeline")
  expect_match(a[1], "Karenia brevis", fixed = TRUE)
  expect_match(a[1], "not an FWC or USF product", fixed = TRUE)
  expect_match(a[2], "^Red tide status reports")
  for (mark in c("[", "](", "*", "> ")) expect_false(any(grepl(mark, a, fixed = TRUE)))
  expect_equal(attribution_text(portal_root, reports = FALSE), a[1])
  expect_match(attribution_text(portal_root, urls = TRUE)[1], "WFS-FEM/RedTideMaps (https://github.com/WFS-FEM/RedTideMaps)", fixed = TRUE)
  expect_error(attribution_text(file.path(tempdir(), "no_such_root")), "No ATTRIBUTION.md")
})

test_that("the reports of a month read as plain text, the report dates in place of the links", {
  n <- read_notes(file.path(portal_root, "tests", "testthat", "fixtures", "mini_notes"))
  l <- notes_text_lines(n, "201604")   # a bloom month, one report
  expect_length(l, 8)
  expect_equal(l[1], "FWC reports: 1 report: Apr 8")
  expect_match(l[2], "^Headline: “A bloom of the Florida red tide organism.*” \\(Apr 8, 2016\\)$")
  expect_equal(l[3], "Highest concentration: high (bloom); East coast: background")
  expect_equal(notes_text_lines(n, "201108")[1], "FWC reports: 2 reports: Aug 5, Aug 9")
  expect_match(notes_text_lines(n, "200401")[7], "^NOAA HAB-OFS: 1 bulletin: “.*” \\(Jan 12\\)$")
  expect_equal(notes_text_lines(n, "198501")[1], "FWC reports: none existed before 2001")
  expect_equal(notes_text_lines(n, "202402")[8], "Other copies: none")
  expect_length(notes_text_lines(n, "202402"), 8)   # the same lines in every month
  expect_false(any(grepl("  ", unlist(lapply(c("201604", "201108", "200401"), function(m) notes_text_lines(n, m))), fixed = TRUE)))
  expect_equal(notes_title(n), "Agency reports")
  expect_equal(notes_title(list(meta = list(title_short = "Red tide reports"))), "Red tide reports")
})

test_that("export_spec names the download, says what it holds and refuses what cannot be made", {
  p <- mini_product()
  sz <- p$style$sizes$export
  s <- export_spec(p, "map", "png", "202402")
  expect_true(s$ok); expect_false(s$zip); expect_equal(s$months, "202402"); expect_equal(s$n, 1)
  expect_equal(s$name, "mini_map_202402.png"); expect_equal(s$files, s$name)
  expect_equal(s$footer$rows, provenance_line(p))
  expect_equal(s$size, list(w = sz$w, h = sz$h + one_row * sz$res, res = 300))   # the main panel's shape and one footer row
  expect_equal(s$label, sprintf("1 PNG file: the map of February 2024, %s x %s px at 300 dpi", fmt_n(s$size$w), fmt_n(s$size$h)))
  r <- export_spec(p, "dashboard", "tif", "202401", "202402", dpi = 150)
  expect_true(r$ok); expect_true(r$zip); expect_equal(r$n, 2)
  expect_equal(r$files, c("mini_dashboard_202401.tif", "mini_dashboard_202402.tif"))
  expect_equal(r$name, "mini_dashboard_202401-202402_tif.zip")
  expect_match(r$label, "^2 TIFF files in one zip: the dashboards of Jan 2024 to Feb 2024, 1,800 x ")
  bad <- export_spec(p, "dashboard", "png", "202402", "202401")
  expect_false(bad$ok); expect_equal(bad$message, "The last month (Jan 2024) is before the first (Feb 2024)")
  expect_equal(export_spec(p, "map", "png", "199001")$message, "No map for the first month (199001): the record runs from Jan 2024 to Feb 2024")
  expect_match(export_spec(p, "map", "png", "202401", "202403")$message, "^No map for the last month \\(202403\\)")   # a placeholder month is not offered
  expect_match(export_spec(p, "map", "gif", "202401")$message, "The format \"gif\" is not available here")
  expect_match(export_spec(p, "series", "png", "202401")$message, "Unknown export: series")
  expect_match(export_spec(p, "map", "png", "202401", dpi = 5000)$message, "between 72 and 600")
  expect_match(export_spec(p, "map", "png", "202401", dpi = "x")$message, "between 72 and 600")
})

test_that("the limits come from the code or the preset, and a range over its limit is refused with the reason", {
  p <- mini_product()
  expect_equal(export_limits()$max_months, EXPORT_MAX_MONTHS)
  expect_equal(export_limits(list(title = "t"))$max_months, EXPORT_MAX_MONTHS)
  lim <- export_limits(list(export = list(max_months = c(map = 1))))
  expect_equal(lim$max_months, c(map = 1, dashboard = EXPORT_MAX_MONTHS[["dashboard"]]))
  expect_equal(export_limits(list(export = list(max_months = list(map = 600, dashboard = 60))))$max_months, c(map = 600, dashboard = 60))
  over <- export_spec(p, "map", "png", "202401", "202402", limits = lim)
  expect_false(over$ok); expect_equal(over$message, "2 months asked; a download of maps holds at most 1 months")
  expect_true(export_spec(p, "dashboard", "png", "202401", "202402", limits = lim)$ok)
  expect_true(export_spec(p, "map", "png", "202401", limits = lim)$ok)
})

test_that("render_image writes PNG, TIFF and JPG of the requested size and leaves nothing behind on failure", {
  skip_if_not_installed("png")
  d <- export_tmp("render_image_test")
  draw <- function() { par(mar = c(0, 0, 0, 0)); plot.new(); text(0.5, 0.5, "x") }
  fmts <- export_formats()
  expect_true("png" %in% fmts); expect_equal(format_label("tif"), "TIFF")
  f <- file.path(d, "a.png"); render_image(f, "png", 300, 200, 72, draw())
  expect_equal(signature_of(f), c(0x89, 0x50, 0x4E, 0x47)); expect_equal(png_size(f), c(300, 200))
  render_image(f, "png", 150, 100, 72, draw())   # an older file is replaced
  expect_equal(png_size(f), c(150, 100))
  made <- "a.png"
  if ("tif" %in% fmts) {
    f <- file.path(d, "a.tif"); render_image(f, "tif", 300, 200, 72, draw()); made <- c(made, "a.tif")
    expect_true(identical(signature_of(f), c(0x49L, 0x49L, 0x2AL, 0x00L)) || identical(signature_of(f), c(0x4DL, 0x4DL, 0x00L, 0x2AL)))
  }
  if ("jpg" %in% fmts) {
    f <- file.path(d, "a.jpg"); render_image(f, "jpg", 300, 200, 72, draw()); made <- c(made, "a.jpg")
    expect_equal(signature_of(f, 3), c(0xFF, 0xD8, 0xFF))
  }
  expect_error(render_image(file.path(d, "b.png"), "png", 100, 100, 72, stop("boom")), "Rendering failed: b.png \\(boom\\)")
  expect_error(render_image(file.path(d, "b.bmp"), "bmp", 100, 100, 72, draw()), "Unknown image format")
  expect_setequal(list.files(d), made)   # no partial file, nothing for the failed drawings
  unlink(d, recursive = TRUE)
})

test_that("the map exports as the main panel, unchanged, above its footer strip", {
  skip_if_not_installed("png")
  p <- notes_product(credit = mini_credit)
  d <- export_tmp("export_map_test")
  sz <- p$style$sizes$export
  s <- export_spec(p, "map", "png", "202402")
  expect_equal(s$footer$rows, export_footer(p))   # three short lines: three rows at the full size
  f <- export_run(p, s, file.path(d, s$name), root = portal_root)
  strip <- 3 * one_row * sz$res
  expect_equal(png_size(f), c(sz$w, sz$h + strip))
  a <- png::readPNG(f)
  plain <- file.path(d, "plain.png")
  render_image(plain, "png", sz$w, sz$h, sz$res, draw_panel(p, "main", "202402"))
  expect_identical(a[seq_len(sz$h), , ], png::readPNG(plain))   # the figure: the panel as it renders alone
  foot <- a[sz$h + seq_len(strip), , 1:3]
  expect_true(any(foot < 0.9))                                   # the strip: the footer text
  expect_true(mean(foot > 0.99) > 0.8)                           # on white
  # at another resolution the same shape, the strip on whole pixels
  s150 <- export_spec(p, "map", "png", "202401", dpi = 150)
  f150 <- export_run(p, s150, file.path(d, s150$name), root = portal_root)
  expect_equal(png_size(f150)[1], sz$w / 2)
  expect_lte(abs(png_size(f150)[2] - (sz$h + strip) / 2), 0.5)
  expect_equal(s150$footer$inches * 150, round(s150$footer$inches * 150))
  unlink(d, recursive = TRUE)
})

test_that("the dashboard exports on its page, taller by the reports row and the footer strip", {
  skip_if_not_installed("png")
  st <- mini_product()$style
  page <- st$sizes$dashboard
  expect_equal(unname(dashboard_inches(st)), c(page$w, page$h))   # the approved page
  expect_equal(dashboard_inches(st, footer_in = 0.3)[["h"]], page$h + 0.3)
  row_in <- DASHBOARD_NOTES_H * (page$h - DASHBOARD_TOP_LINES * 0.2) / sum(DASHBOARD_HEIGHTS)
  expect_equal(dashboard_inches(st, notes = TRUE, footer_in = 0.3)[["h"]], page$h + row_in + 0.3)
  d <- export_tmp("export_dash_test")
  # without notes: the approved page and the strip of the data line
  p0 <- mini_product()
  s0 <- export_spec(p0, "dashboard", "png", "202402", dpi = 100)
  f0 <- export_run(p0, s0, file.path(d, "plain.png"), root = portal_root)
  expect_equal(png_size(f0), c(page$w * 100, round((page$h + one_row) * 100)))
  # with notes and a credit: the reports row and three footer rows
  p <- notes_product(credit = mini_credit)
  s <- export_spec(p, "dashboard", "png", "202402", dpi = 100)
  f <- export_run(p, s, file.path(d, s$name), root = portal_root)
  expect_equal(png_size(f), c(page$w * 100, round((page$h + row_in + 3 * one_row) * 100)))
  expect_equal(unlist(s$size), c(w = page$w * 100, h = round((page$h + row_in + 3 * one_row) * 100), res = 100))
  # draw_dashboard alone: the reports row is ignored for a product without notes; plain lines serve as a footer
  g <- file.path(d, "g.png")
  expect_silent(render_image(g, "png", 1200, 1350, 100, draw_dashboard(p0, "202402", notes = TRUE)))
  expect_silent(render_image(g, "png", 1200, 1650, 100, draw_dashboard(p, "202401", notes = TRUE, footer = c("one", "two"))))
  unlink(d, recursive = TRUE)
})

test_that("a range of months arrives as one zip with the images and a README", {
  skip_if_not_installed("zip")
  p <- notes_product(credit = mini_credit)
  d <- export_tmp("export_zip_test")
  fmt <- if ("jpg" %in% export_formats()) "jpg" else "png"
  s <- export_spec(p, "map", fmt, "202401", "202402", dpi = 150)
  seen <- integer(0)
  f <- export_run(p, s, file.path(d, s$name), root = portal_root, progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(seen, c(1, 2, 2, 2))   # one call per month
  expect_equal(basename(f), sprintf("mini_map_202401-202402_%s.zip", fmt))
  images <- sprintf("mini_map_%s.%s", c("202401", "202402"), fmt)
  expect_setequal(zip::zip_list(f)$filename, c(images, "README.txt"))
  ex <- file.path(d, "unzipped"); zip::unzip(f, exdir = ex)
  expect_true(all(file.info(file.path(ex, images))$size > 1000))
  readme <- readLines(file.path(ex, "README.txt"), encoding = "UTF-8")
  expect_equal(readme[1], "Mini: exported figures")
  expect_true(s$label %in% readme)
  expect_true(all(c(export_footer(p), bundle_line(p)) %in% readme))   # the footer's three lines, then the bundle and its schema
  expect_true(all(paste0("  ", images) %in% readme))
  expect_true(any(grepl("Karenia brevis", readme, fixed = TRUE)))
  expect_false(any(grepl("^Red tide status reports", readme)))   # maps alone show no reports
  expect_false(any(readBin(file.path(ex, "README.txt"), "raw", 1e5) == as.raw(13)))   # LF endings
  # a zip of dashboards names the reports in its attribution
  expect_true(any(grepl("^Red tide status reports", export_readme(p, export_spec(p, "dashboard", "png", "202401", "202402"), portal_root))))
  expect_error(export_run(p, export_spec(p, "map", "png", "199001"), file.path(d, "x.png")), "The export cannot be made: No map for the first month")
  expect_false(file.exists(file.path(d, "x.png")))
  unlink(d, recursive = TRUE)
})

# The pages of a PDF, counted from the page objects the base PDF device writes (no package needed).
pdf_pages <- function(file) length(grepRaw("/Type /Page /Parent", readBin(file, "raw", file.info(file)$size), fixed = TRUE, all = TRUE))

test_that("the year pages are asked for by years, named by them, and refused outside the record", {
  p <- mini_product()
  s <- export_spec(p, "pdf", from = "2024")
  expect_true(s$ok); expect_equal(s$what, "pdf"); expect_equal(s$years, 2024L); expect_equal(s$n, 1); expect_false(s$zip)
  expect_equal(s$name, "mini_maps_2024.pdf"); expect_equal(s$files, s$name)
  expect_equal(s$months, c("202401", "202402"))   # the months with a map
  expect_equal(s$size, list(w = 8.5, h = 11))      # US letter, portrait
  expect_equal(s$footer$rows, provenance_line(p))
  expect_equal(s$label, "1 PDF file: the maps of 2024, twelve months a page, 1 year page and a closing page, US letter")
  expect_equal(export_spec(p, "pdf", from = 2024, to = 2024)$name, "mini_maps_2024.pdf")   # a number serves as a year
  expect_equal(export_spec(p, "pdf", from = "1999")$message, "No maps for the first year (1999): the record runs from 2024 to 2024")
  expect_match(export_spec(p, "pdf", from = "2024", to = "2030")$message, "^No maps for the last year \\(2030\\)")
  expect_match(export_spec(p, "pdf", from = "202401")$message, "^No maps for the first year \\(202401\\)")   # a month is not a year
  # a record of two years: a range, its name, the reversed range; the month limits do not apply
  q <- p; q$viewer_months <- c("202312", p$viewer_months)
  r <- export_spec(q, "pdf", from = "2023", to = "2024", limits = export_limits(list(export = list(max_months = c(map = 1, dashboard = 1)))))
  expect_true(r$ok); expect_equal(r$years, 2023:2024); expect_equal(r$n, 2)
  expect_equal(r$name, "mini_maps_2023-2024.pdf")
  expect_equal(r$label, "1 PDF file: the maps of 2023 to 2024, twelve months a page, 2 year pages and a closing page, US letter")
  expect_equal(export_spec(q, "pdf", from = "2024", to = "2023")$message, "The last year (2023) is before the first (2024)")
})

test_that("the year pages arrive as one PDF: a page per year and the closing page, the hyphens plain", {
  p <- notes_product(credit = mini_credit)
  d <- export_tmp("export_pdf_test")
  s <- export_spec(p, "pdf", from = "2024")
  expect_equal(s$footer$rows, export_footer(p))
  seen <- integer(0)
  f <- export_run(p, s, file.path(d, s$name), root = portal_root, progress = function(i, n) seen <<- c(seen, i, n))
  expect_equal(seen, c(1, 1))   # one call per year
  expect_equal(signature_of(f), utf8ToInt("%PDF"))
  expect_equal(pdf_pages(f), 2)
  # two years, the first without a map: a page for each and the closing page
  r <- s; r$years <- 2023:2024; r$n <- 2
  g <- export_run(p, r, file.path(d, "two.pdf"), root = portal_root)
  expect_equal(pdf_pages(g), 3)
  # a failure leaves nothing: the attribution is read before the device opens; a failed drawing removes its file
  expect_error(export_run(p, s, file.path(d, "x.pdf"), root = file.path(tempdir(), "no_such_root")), "No ATTRIBUTION.md")
  expect_error(render_pdf(file.path(d, "b.pdf"), 4, 4, "t", stop("boom")), "Rendering failed: b.pdf \\(boom\\)")
  expect_setequal(list.files(d), c(s$name, "two.pdf"))
  # on the PDF device the hyphens are sent as the hyphen glyph; elsewhere the text is left alone
  expect_equal(device_text("a-b 2024-03-01"), "a-b 2024-03-01")
  grDevices::pdf(NULL); on_pdf <- device_text("a-b"); grDevices::dev.off()
  expect_equal(on_pdf, "a\u00adb")
  # the pages draw on an image device as well
  skip_if_not_installed("png")
  expect_silent(render_image(file.path(d, "page.png"), "png", 850, 1100, 100, draw_year_page(p, 2024, year_page_footer(p))))
  expect_silent(render_image(file.path(d, "close.png"), "png", 850, 1100, 100, draw_closing_page(p, attribution_text(portal_root, reports = FALSE), year_page_footer(p))))
  # the text of the pages, read back
  skip_if_not_installed("pdftools")
  txt <- pdftools::pdf_text(f)
  count <- function(what, x) lengths(regmatches(x, gregexpr(what, x, fixed = TRUE)))
  expect_match(txt[1], "Mini, 2024", fixed = TRUE)
  expect_equal(count("exposure ", txt[1]), 2)    # January and February: the month and the exposure line
  expect_equal(count("no map", txt[1]), 10)      # the placeholder of March and the months outside the record
  for (m in sprintf("%s 2024", month.abb)) expect_match(txt[1], m, fixed = TRUE)
  expect_match(txt[1], "maps built 2024-03-01", fixed = TRUE)   # plain hyphens, not minus signs
  expect_match(txt[1], "Supported by C.", fixed = TRUE)
  expect_false(any(grepl("\u2212", txt)))
  expect_match(txt[2], "Mini: about these pages", fixed = TRUE)
  expect_match(txt[2], "Karenia brevis", fixed = TRUE)
  expect_false(grepl("Red tide status reports", txt[2], fixed = TRUE))   # the pages show no reports
  expect_match(txt[2], sub("\\.$", "", bundle_line(p)), fixed = TRUE)
  expect_match(txt[2], "Made by A and B.", fixed = TRUE)                  # the footer on the closing page too
  unlink(d, recursive = TRUE)
})

# The palette of an export (a product with more than one palette, bundle schema 1.1): the fixture
# product with the rainbow, its default, and the red.
test_that("an export takes a palette by name: the default's names stay, another marks them and the line says so", {
  p <- mini_product_palettes()
  s0 <- export_spec(p, "map", from = "202402")
  expect_equal(s0$palette, "rainbow"); expect_equal(s0$name, "mini_map_202402.png")
  expect_false(grepl("palette", s0$label, fixed = TRUE))
  same <- c("name", "files", "label", "palette")
  expect_identical(export_spec(p, "map", from = "202402", palette = "rainbow")[same], s0[same])   # the default by name
  s <- export_spec(p, "map", from = "202402", palette = "red")
  expect_true(s$ok); expect_equal(s$palette, "red"); expect_equal(s$name, "mini_map_202402_red.png")
  expect_match(s$label, "^1 PNG file: the map of February 2024, .* dpi, Red palette$")
  expect_identical(export_spec(with_palette(p, "red"), "map", from = "202402")[same], s[same])     # the product already in that palette
  expect_identical(export_spec(with_palette(p, "red"), "map", from = "202402", palette = "rainbow")[same], s0[same])
  z <- export_spec(p, "map", from = "202401", to = "202402", palette = "red")
  expect_equal(z$name, "mini_map_202401-202402_red_png.zip"); expect_equal(z$files, c("mini_map_202401_red.png", "mini_map_202402_red.png"))
  expect_match(z$label, ", Red palette$")
  expect_equal(export_spec(p, "dashboard", format = "tif", from = "202401", palette = "red")$name, "mini_dashboard_202401_red.tif")
  y <- export_spec(p, "pdf", from = "2024", palette = "red")
  expect_equal(y$palette, "red"); expect_equal(y$name, "mini_maps_2024_red.pdf"); expect_match(y$label, "US letter, Red palette$")
  expect_equal(export_spec(p, "pdf", from = "2024")$name, "mini_maps_2024.pdf")
  # a palette the product lacks is refused with the palettes it has; a product with one palette has only its own
  b <- export_spec(p, "map", from = "202402", palette = "blue")
  expect_false(b$ok); expect_equal(b$message, "No palette \"blue\" for Mini (available: rainbow, red)")
  expect_false(export_spec(p, "pdf", from = "2024", palette = c("rainbow", "red"))$ok)
  one <- mini_product()
  expect_equal(export_spec(one, "map", from = "202402")$palette, "default")
  expect_true(export_spec(one, "map", from = "202402", palette = "default")$ok)
  expect_false(export_spec(one, "map", from = "202402", palette = "red")$ok)
})

test_that("an export is drawn in the palette of its request, whichever palette the product object is in", {
  skip_if_not_installed("png")
  p <- mini_product_palettes(); r <- with_palette(p, "red")
  d <- export_tmp("export_palette_test")
  s0 <- export_spec(p, "map", from = "202402"); s <- export_spec(p, "map", from = "202402", palette = "red")
  f0 <- export_run(p, s0, file.path(d, s0$name), root = portal_root)
  f1 <- export_run(p, s, file.path(d, s$name), root = portal_root)
  a0 <- png::readPNG(f0); a1 <- png::readPNG(f1)
  expect_equal(dim(a1), dim(a0)); expect_false(identical(a1, a0))
  # the same file from the product in the red palette, and the rainbow from that product by its spec
  expect_identical(png::readPNG(export_run(r, s, file.path(d, "from_red.png"), root = portal_root)), a1)
  expect_identical(png::readPNG(export_run(r, s0, file.path(d, "back.png"), root = portal_root)), a0)
  # the red map is the main panel of the product in the red palette, as it renders alone, above its strip
  sz <- p$style$sizes$export
  render_image(file.path(d, "panel.png"), "png", sz$w, sz$h, sz$res, draw_panel(r, "main", "202402"))
  expect_identical(a1[seq_len(sz$h), , ], png::readPNG(file.path(d, "panel.png")))
  unlink(d, recursive = TRUE)
})

test_that("the README of a zip and the closing page of the PDF name the palette of a product with more than one", {
  p <- mini_product_palettes(); one <- mini_product()
  expect_null(palette_line(one))
  expect_equal(palette_line(p), "Map palette: ROYGB."); expect_equal(palette_line(with_palette(p, "red")), "Map palette: Red.")
  z <- export_spec(p, "map", from = "202401", to = "202402", palette = "red")
  expect_true("Map palette: Red." %in% export_readme(with_palette(p, "red"), z, root = portal_root))
  expect_true("Map palette: ROYGB." %in% export_readme(p, export_spec(p, "map", from = "202401", to = "202402"), root = portal_root))
  expect_false(any(grepl("^Map palette", export_readme(one, export_spec(one, "map", from = "202401", to = "202402"), root = portal_root))))
  skip_if_not_installed("zip"); skip_if_not_installed("png")
  d <- export_tmp("export_palette_zip")
  f <- export_run(p, z, file.path(d, z$name), root = portal_root)   # from the product in its default palette
  expect_setequal(zip::zip_list(f)$filename, c("mini_map_202401_red.png", "mini_map_202402_red.png", "README.txt"))
  zip::unzip(f, files = "README.txt", exdir = d)
  expect_true("Map palette: Red." %in% readLines(file.path(d, "README.txt")))
  skip_if_not_installed("pdftools")
  y <- export_spec(p, "pdf", from = "2024", palette = "red")
  txt <- pdftools::pdf_text(export_run(p, y, file.path(d, y$name), root = portal_root))
  expect_match(txt[2], "Map palette: Red.", fixed = TRUE)
  txt0 <- pdftools::pdf_text(export_run(one, export_spec(one, "pdf", from = "2024"), file.path(d, "one.pdf"), root = portal_root))
  expect_false(grepl("Map palette", txt0[2], fixed = TRUE))
  unlink(d, recursive = TRUE)
})

# The Export dialog (R/mod_export.R): its tags, the request its inputs make, and its server with the
# downloads run. The inputs as the dialog reports them when it opens on February 2024.
dialog_inputs <- function(...) utils::modifyList(
  list(what = "map", span = "one", format = "png", dpi = "300", from_year = "2024", from_month = "01", to_year = "2024", to_month = "02",
       year_from = "2024", year_to = "2024"), list(...))

test_that("the sidebar carries the Export button under the series select", {
  p <- mini_product()
  site <- list(title = "Mini Portal", products = "mini", play_interval_ms = 200, speeds_ms = c(500, 200, 100), preload_all = FALSE)
  html <- as.character(htmltools::renderTags(app_ui(site, list(mini = p)))$html)
  expect_match(html, "id=\"mini-export-open\"", fixed = TRUE)
  expect_match(html, "export-open", fixed = TRUE)   # the class www/keys.js pauses the play on
  expect_lt(regexpr("mini-series-metric", html, fixed = TRUE), regexpr("mini-export-open", html, fixed = TRUE))
})

test_that("the dialog is preset to the month shown, carries the module's namespace and names the limits", {
  p <- mini_product()
  ns <- shiny::NS("mini-export")
  html <- as.character(htmltools::renderTags(export_dialog(ns, p, "202402"))$html)
  expect_match(html, "Export: Mini", fixed = TRUE)
  expect_match(html, "The month shown (February 2024)", fixed = TRUE)
  for (id in c("what", "span", "from_month", "from_year", "to_month", "to_year", "format", "dpi", "year_from", "year_to", "summary", "download"))
    expect_match(html, sprintf("id=\"mini-export-%s\"", id), fixed = TRUE)
  expect_match(html, "data-ns-prefix=\"mini-export-\"", fixed = TRUE)   # the conditions read the module's own inputs
  expect_match(html, "One download holds at most 120 maps or 24 dashboards.", fixed = TRUE)
  expect_match(html, "the record runs from 2024 to 2024", fixed = TRUE)
  expect_match(html, "value=\"map\" checked", fixed = TRUE); expect_match(html, "value=\"one\" checked", fixed = TRUE)
  for (label in names(export_formats())) expect_match(html, sprintf(">%s</option>", label), fixed = TRUE)
  # a range opens on the year of the month shown: January to February 2024 here
  sel <- function(id) sub("^.*<option value=\"([^\"]*)\" selected.*$", "\\1", regmatches(html, regexpr(sprintf("(?s)<select[^>]*id=\"mini-export-%s\".*?</select>", id), html, perl = TRUE)))
  expect_equal(c(sel("from_month"), sel("from_year"), sel("to_month"), sel("to_year")), c("01", "2024", "02", "2024"))
  expect_equal(c(sel("year_from"), sel("year_to"), sel("format"), sel("dpi")), c("2024", "2024", "png", "300"))
  # a month the product lacks (a shared month control): the last month of the product
  expect_match(as.character(htmltools::renderTags(export_dialog(ns, p, "199001"))$html), "The month shown (February 2024)", fixed = TRUE)
  # the preset's limits, and the state the dialog opens on
  other <- as.character(htmltools::renderTags(export_dialog(ns, p, "202401", export_limits(list(export = list(max_months = c(map = 6, dashboard = 2)))), what = "pdf", span = "range"))$html)
  expect_match(other, "at most 6 maps or 2 dashboards", fixed = TRUE)
  expect_match(other, "value=\"pdf\" checked", fixed = TRUE); expect_match(other, "value=\"range\" checked", fixed = TRUE)
  expect_match(other, "The month shown (January 2024)", fixed = TRUE)
})

test_that("the dialog's inputs make the request: the month shown, a range, the year pages", {
  p <- mini_product()
  expect_null(export_request(p, list(), "202402"))                 # the dialog has not opened
  expect_null(export_request(p, list(what = "map"), "202402"))     # nor reported its other inputs
  s <- export_request(p, dialog_inputs(), "202402")
  expect_true(s$ok); expect_equal(s$name, "mini_map_202402.png")
  expect_equal(export_request(p, dialog_inputs(what = "dashboard", format = "tif", dpi = "150"), "202401")$name, "mini_dashboard_202401.tif")
  r <- export_request(p, dialog_inputs(span = "range"), "202402")
  expect_true(r$zip); expect_equal(r$name, "mini_map_202401-202402_png.zip")
  expect_equal(export_request(p, dialog_inputs(span = "range", from_month = "02", to_month = "01"), "202402")$message, "The last month (Jan 2024) is before the first (Feb 2024)")
  expect_match(export_request(p, dialog_inputs(span = "range", to_month = "05"), "202402")$message, "^No map for the last month \\(202405\\)")
  expect_null(export_request(p, dialog_inputs(span = "range", to_month = NULL), "202402"))
  over <- export_request(p, dialog_inputs(span = "range"), "202402", export_limits(list(export = list(max_months = c(map = 1)))))
  expect_equal(over$message, "2 months asked; a download of maps holds at most 1 months")
  y <- export_request(p, dialog_inputs(what = "pdf"), "202402")
  expect_true(y$ok); expect_equal(y$name, "mini_maps_2024.pdf")
  expect_null(export_request(p, dialog_inputs(what = "pdf", year_to = NULL), "202402"))
})

test_that("the dialog offers the palettes of a product with more than one, preset to the palette shown, and the request takes the choice", {
  ns <- shiny::NS("mini-export")
  html_of <- function(...) as.character(htmltools::renderTags(export_dialog(ns, ...))$html)
  expect_false(grepl("mini-export-palette", html_of(mini_product(), "202402"), fixed = TRUE))   # one palette: no choice
  p <- mini_product_palettes()
  html <- html_of(p, "202402")
  expect_match(html, "id=\"mini-export-palette\"", fixed = TRUE); expect_match(html, "Map palette", fixed = TRUE)
  expect_match(html, "value=\"rainbow\" checked", fixed = TRUE); expect_false(grepl("value=\"red\" checked", html, fixed = TRUE))
  expect_match(html, "<span>ROYGB</span>", fixed = TRUE); expect_match(html, "<span>Red</span>", fixed = TRUE)   # the names of the app's toggle
  expect_lt(regexpr("mini-export-year_to", html, fixed = TRUE), regexpr("mini-export-palette", html, fixed = TRUE))   # under the images' and the year pages' inputs
  expect_lt(regexpr("mini-export-palette", html, fixed = TRUE), regexpr("mini-export-summary", html, fixed = TRUE))
  red <- html_of(p, "202402", palette = "red")
  expect_match(red, "value=\"red\" checked", fixed = TRUE); expect_false(grepl("value=\"rainbow\" checked", red, fixed = TRUE))
  expect_match(html_of(p, "202402", palette = "blue"), "value=\"rainbow\" checked", fixed = TRUE)   # an unknown palette: the default
  # the requests
  expect_null(export_request(p, dialog_inputs(), "202402"))   # the palette not yet reported
  expect_equal(export_request(p, dialog_inputs(palette = "rainbow"), "202402")$name, "mini_map_202402.png")
  expect_equal(export_request(p, dialog_inputs(palette = "red"), "202402")$name, "mini_map_202402_red.png")
  expect_equal(export_request(p, dialog_inputs(palette = "red", span = "range"), "202402")$name, "mini_map_202401-202402_red_png.zip")
  expect_equal(export_request(p, dialog_inputs(palette = "red", what = "pdf"), "202402")$name, "mini_maps_2024_red.pdf")
  expect_false(export_request(p, dialog_inputs(palette = "blue"), "202402")$ok)
  expect_equal(export_request(mini_product(), dialog_inputs(palette = "red"), "202402")$name, "mini_map_202402.png")   # one palette: the input is not read
})

test_that("the dialog's server says what a request holds, refuses with the reason, and downloads under the name", {
  skip_if_not_installed("shiny"); skip_if_not_installed("png"); skip_if_not_installed("zip")
  p <- notes_product(credit = mini_credit)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  site <- list(export = list(max_months = c(map = 2, dashboard = 1)))
  shiny::testServer(mod_export_server, args = list(product = p, month = month, site = site, root = portal_root), {
    expect_null(session$returned$spec())            # nothing asked before the dialog opens
    session$setInputs(open = 1)
    expect_equal(session$returned$opened(), "202402")
    do.call(session$setInputs, dialog_inputs())
    expect_match(output$summary$html, "1 PNG file: the map of February 2024", fixed = TRUE)
    expect_false(grepl("export-refused", output$summary$html, fixed = TRUE))
    expect_equal(output$ok, "yes")
    f <- output$download
    expect_equal(basename(f), "mini_map_202402.png"); expect_equal(signature_of(f), c(0x89, 0x50, 0x4E, 0x47))
    # a range, as one zip with its README
    session$setInputs(span = "range")
    expect_match(output$summary$html, "2 PNG files in one zip", fixed = TRUE)
    f <- output$download
    expect_equal(basename(f), "mini_map_202401-202402_png.zip")
    expect_setequal(zip::zip_list(f)$filename, c("mini_map_202401.png", "mini_map_202402.png", "README.txt"))
    # over the preset's limit: the reason in place of the summary, the download button's panel hidden, no file
    session$setInputs(what = "dashboard")
    expect_match(output$summary$html, "export-refused", fixed = TRUE)
    expect_match(output$summary$html, "2 months asked; a download of dashboards holds at most 1 months", fixed = TRUE)
    expect_equal(output$ok, "no")
    expect_error(output$download)
    # the year pages
    session$setInputs(what = "pdf")
    expect_match(output$summary$html, "1 PDF file: the maps of 2024", fixed = TRUE)
    f <- output$download
    expect_equal(basename(f), "mini_maps_2024.pdf"); expect_equal(pdf_pages(f), 2)
    # the month control moves on; the dialog opens on the new month
    month$yrmo("202401"); session$setInputs(open = 2)
    expect_equal(session$returned$opened(), "202401")
    session$setInputs(what = "dashboard", span = "one", format = "jpg", dpi = "150")
    if ("jpg" %in% export_formats()) expect_equal(basename(output$download), "mini_dashboard_202401.jpg")
  })
})

test_that("the dialog's server opens on the palette the screen shows and downloads in the palette chosen", {
  skip_if_not_installed("shiny"); skip_if_not_installed("png")
  p <- mini_product_palettes()
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  shown <- shiny::reactiveVal("red")
  shiny::testServer(mod_export_server, args = list(product = p, month = month, root = portal_root, palette = shown), {
    session$setInputs(open = 1)
    expect_equal(session$returned$palette(), "red")   # the screen shows the red maps: the dialog opens on them
    do.call(session$setInputs, dialog_inputs())
    expect_null(session$returned$spec())              # the dialog has not reported its palette yet
    session$setInputs(palette = "red")
    expect_match(output$summary$html, "1 PNG file: the map of February 2024", fixed = TRUE)
    expect_match(output$summary$html, "Red palette", fixed = TRUE)
    f <- output$download
    expect_equal(basename(f), "mini_map_202402_red.png"); expect_equal(signature_of(f), c(0x89, 0x50, 0x4E, 0x47))
    red <- png::readPNG(f)
    # the other palette, chosen in the dialog: the unmarked name, another image
    session$setInputs(palette = "rainbow")
    expect_false(grepl("palette", output$summary$html, fixed = TRUE))
    g <- output$download
    expect_equal(basename(g), "mini_map_202402.png"); expect_false(identical(png::readPNG(g), red))
    # the screen goes back to the default palette; the dialog opens on it
    shown("rainbow"); session$setInputs(open = 2)
    expect_equal(session$returned$palette(), "rainbow")
  })
  # without a palette reactive, and for a product with one palette: the product's default
  shiny::testServer(mod_export_server, args = list(product = p, month = month, root = portal_root), {
    session$setInputs(open = 1)
    expect_equal(session$returned$palette(), "rainbow")
  })
  shiny::testServer(mod_export_server, args = list(product = mini_product(), month = month, root = portal_root), {
    session$setInputs(open = 1)
    expect_equal(session$returned$palette(), "default")
  })
})

test_that("WFS_PORTAL_OPEN=export opens the dialog when the session starts", {
  skip_if_not_installed("shiny")
  p <- mini_product()
  month <- list(yrmo = shiny::reactiveVal("202401"), index = shiny::reactiveVal(1))
  old <- Sys.getenv("WFS_PORTAL_OPEN", NA)
  on.exit(if (is.na(old)) Sys.unsetenv("WFS_PORTAL_OPEN") else Sys.setenv(WFS_PORTAL_OPEN = old))
  Sys.setenv(WFS_PORTAL_OPEN = "export:pdf")
  shiny::testServer(mod_export_server, args = list(product = p, month = month, root = portal_root), {
    session$flushReact()
    expect_equal(session$returned$opened(), "202401")
  })
  Sys.unsetenv("WFS_PORTAL_OPEN")
  shiny::testServer(mod_export_server, args = list(product = p, month = month, root = portal_root), {
    session$flushReact()
    expect_null(session$returned$opened())
  })
})
