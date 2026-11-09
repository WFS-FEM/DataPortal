# The notes contract (R/notes_read.R) and the notes box (R/mod_notes.R) on the fixture notes folder
# (tests/testthat/fixtures/mini_notes: a trial build of datasets/redtide_reports over nine stored
# copies, 1985-01 to 2024-09; months with reports: 2004-01 (NOAA only), 2010-09, 2011-08 (two
# reports), 2016-04 (a bloom), 2017-01, 2018-05 (NOAA only), 2021-12, 2024-09).
notes_dir <- file.path(portal_root, "tests", "testthat", "fixtures", "mini_notes")

test_that("the notes folder reads and verifies", {
  n <- read_notes(notes_dir)
  expect_equal(n$id, "redtide_reports")
  expect_equal(n$meta$schema_version, "1.0")
  expect_true(all(c("yrmo", "coverage_tier", "headline_quote", "report_ids", "noaa_report_ids", "note") %in% names(n$months)))
  expect_equal(n$months$yrmo[1], "198501")
  expect_false(anyDuplicated(n$months$yrmo) > 0)
  expect_true(nrow(n$reports) >= 9)
  expect_true(all(n$reports$report_id[grepl("^fwc_", n$reports$report_id)] %in% unlist(strsplit(n$months$report_ids[nzchar(n$months$report_ids) & !is.na(n$months$report_ids)], ";"))))
})

test_that("a tampered copy and a foreign schema are refused", {
  tmp <- file.path(tempdir(), "notes_tamper"); unlink(tmp, recursive = TRUE); dir.create(tmp)
  file.copy(list.files(notes_dir, full.names = TRUE), tmp)
  expect_silent(read_notes(tmp))
  cat("x\n", file = file.path(tmp, "months.csv"), append = TRUE)
  expect_error(read_notes(tmp), "does not match its manifest")
  expect_silent(read_notes(tmp, verify = FALSE))
  m <- jsonlite::fromJSON(file.path(tmp, "meta.json")); m$schema_version <- "2.0"
  write_json_lf(m, file.path(tmp, "meta.json"))
  expect_error(read_notes(tmp, verify = FALSE), "notes 1.x")
  expect_error(read_notes(file.path(tempdir(), "no_such_notes")), "lacks")
})

test_that("notes_for_month picks the month's reports, NOAA bulletins and links", {
  n <- read_notes(notes_dir)
  m <- notes_for_month(n, "201108")
  expect_equal(m$row$coverage_tier, "A")
  expect_equal(m$reports$report_date, c("2011-08-05", "2011-08-09"))
  expect_equal(nrow(m$noaa), 0)
  m2 <- notes_for_month(n, "200401")
  expect_equal(m2$row$coverage_tier, "C"); expect_equal(nrow(m2$reports), 0); expect_equal(nrow(m2$noaa), 1)
  expect_null(notes_for_month(n, "190001"))
})

test_that("notes_lines gives the same lines in every tier, with the quote and the links", {
  n <- read_notes(notes_dir)
  keys <- function(yrmo) vapply(notes_lines(n, yrmo), function(l) l$key, character(1))
  k <- keys("201604")
  expect_equal(k, c("FWC reports", "Headline", "Highest concentration", "Counties", "Fish kills", "Respiratory irritation", "NOAA HAB-OFS", "Other copies"))
  expect_equal(keys("199009"), k); expect_equal(keys("201406"), k); expect_equal(keys("200401"), k)
  l <- notes_lines(n, "201604")
  expect_equal(l[[1]]$value, "1 report:")
  expect_equal(gsub("\\s+", " ", l[[1]]$links$text), "Apr 8")
  expect_match(l[[1]]$links$href, "^http://web\\.archive\\.org/web/20160413021127")   # a page capture opens at its archived copy
  expect_equal(l[[1]]$links$title, "FWC status page, archived copy (Internet Archive)")
  expect_match(l[[2]]$value, "^“A bloom of the Florida red tide organism")
  expect_match(l[[3]]$value, "^high \\(bloom\\)")
  expect_match(l[[5]]$value, "^reported \\(Pinellas\\)")
  pre <- notes_lines(n, "199009")
  expect_equal(pre[[1]]$value, "none existed before 2001")
  expect_match(pre[[2]]$value, "^No FWC status report existed before 2001")
  expect_equal(pre[[3]]$value, "not stated")
  gap <- notes_lines(n, "201406")
  expect_equal(gap[[1]]$value, "none retrieved for this month")
  noaa <- notes_lines(n, "200401")
  expect_match(noaa[[7]]$value, "^1 bulletin: “")
  expect_equal(noaa[[7]]$links$title, "NOAA HAB-OFS bulletin (PDF)")
  expect_equal(notes_lines(n, "190001")[[1]]$value, "no month")
})

test_that("the notes box renders the lines with bold keys and links in new tabs", {
  n <- read_notes(notes_dir)
  product <- list(notes = n)
  shiny::testServer(mod_notes_server, args = list(product = product, month = list(yrmo = shiny::reactiveVal("201604"))), {
    html <- as.character(output$box$html)
    expect_match(html, "info-key")
    expect_match(html, "FWC reports: ")
    expect_match(html, "target=\"_blank\"")
    expect_match(html, "rel=\"noopener\"")
    expect_match(html, "A bloom of the Florida red tide organism")
    session$setInputs()
  })
  shiny::testServer(mod_notes_server, args = list(product = product, month = list(yrmo = shiny::reactiveVal("199009"))), {
    expect_match(as.character(output$box$html), "none existed before 2001")
  })
})

test_that("the product composes the notes box in the right column and starts its server", {
  d <- product_def(id = "x", name = "X", bundle = "mini_toy", layer = "mini", source = list(repo = "none/none", path = "p", branch = "main"),
                   panels = c("map", "info", "thumbs", "notes"), style_file = "config/style/redtide.json", info = "info_lines_redtide", notes = "tests/testthat/fixtures/mini_notes")
  p <- make_product(d, read_bundle(fixture_dir), root = portal_root)
  html <- as.character(htmltools::renderTags(mod_product_ui("x", p, "portrait"))$html)
  side <- regmatches(html, regexpr("<div class=\"dash-side\">.*?<div class=\"dash-hist\">", html))
  expect_match(side, "id=\"x-info-box\"")
  expect_match(side, "id=\"x-notes-box\"")
  expect_true(regexpr("x-thumbs", side) < regexpr("x-notes-box", side))   # under the thumbnails
  tmp <- file.path(tempdir(), "notes_cache_root"); dir.create(tmp, showWarnings = FALSE)
  shiny::testServer(mod_product_server, args = list(product = p, month = list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2)), site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = tmp), {
    session$elapse(150)
    expect_match(as.character(output[["notes-box"]]$html), "Red tide reports|Agency reports")
    expect_match(as.character(output[["notes-box"]]$html), "FWC reports: ")
  })
  html2 <- as.character(htmltools::renderTags(mod_product_ui("m", mini_product(), "portrait"))$html)
  expect_false(grepl("notes-box", html2))
})

test_that("the About panel names the reports dataset when a product carries notes", {
  d <- product_def(id = "x", name = "X", bundle = "mini_toy", layer = "mini", source = list(repo = "none/none", path = "p", branch = "main"),
                   panels = c("map", "info", "notes"), style_file = "config/style/redtide.json", info = "info_lines_redtide", notes = "tests/testthat/fixtures/mini_notes")
  p <- make_product(d, read_bundle(fixture_dir), root = portal_root)
  html <- as.character(htmltools::renderTags(about_ui(list(title = "t"), list(x = p)))$html)
  expect_match(html, "Red tide status reports")
  expect_match(html, "datasets/redtide_reports")
  expect_match(html, "Reports: redtide_reports 0\\.0\\.1")
  html2 <- as.character(htmltools::renderTags(about_ui(list(title = "t"), list(m = mini_product())))$html)
  expect_false(grepl("Red tide status reports", html2))
})

test_that("product_def takes a notes folder and make_product drops the panel without one", {
  expect_error(product_def(id = "x", name = "X", bundle = "b", layer = "l", source = list(repo = "r", path = "p", branch = "b"), panels = c("map", "notes"), style_file = "s", info = "i"), "needs a notes folder")
  d <- product_def(id = "x", name = "X", bundle = "mini_toy", layer = "mini", source = list(repo = "none/none", path = "p", branch = "main"),
                   panels = c("map", "info", "notes"), style_file = "config/style/redtide.json", info = "info_lines_redtide", notes = "tests/testthat/fixtures/mini_notes")
  p <- make_product(d, read_bundle(fixture_dir), root = portal_root)
  expect_true("notes" %in% p$panels)
  expect_equal(p$notes$id, "redtide_reports")
  expect_equal(p$source$notes_version, "0.0.1")
  d2 <- product_def(id = "x", name = "X", bundle = "mini_toy", layer = "mini", source = list(repo = "none/none", path = "p", branch = "main"),
                    panels = c("map", "info"), style_file = "config/style/redtide.json", info = "info_lines_redtide")
  p2 <- make_product(d2, read_bundle(fixture_dir), root = portal_root)
  expect_null(p2$notes); expect_false("notes" %in% p2$panels)
  d3 <- product_def(id = "x", name = "X", bundle = "mini_toy", layer = "mini", source = list(repo = "none/none", path = "p", branch = "main"),
                    panels = c("map", "notes"), style_file = "config/style/redtide.json", info = "info_lines_redtide", notes = "no/such/folder")
  expect_error(make_product(d3, read_bundle(fixture_dir), root = portal_root), "notes folder of product x is missing")
})
