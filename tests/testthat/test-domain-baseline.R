# The whole domain as the Dashboard showed it before it had a region (issue #19): every message a
# scripted session of the product module sends to the browser, act by act, with the key information
# after each act, compared with the log stored when the branch of #19 started
# (fixtures/domain_baseline/messages.txt, written at 0c7e2b5, before any change). A session that
# never chooses a region must send what it sent then, message for message: the same images of the
# cache, the same values for the hover, the same series and its tips, the same preload.
# The log is written again only when the whole domain's messages are meant to change:
#   WFS_PORTAL_BASELINE=write Rscript -e 'testthat::test_file("tests/testthat/test-domain-baseline.R")'
skip_if_not_installed("shiny"); skip_if_not_installed("png")

baseline_file <- file.path(portal_root, "tests", "testthat", "fixtures", "domain_baseline", "messages.txt")

# A test session that keeps every custom message it is asked to send, in order: shiny's own test
# session with its sendCustomMessage(), which does nothing, replaced by one that takes note.
recording_session <- function() {
  s <- shiny::MockShinySession$new(); log <- new.env(); log$sent <- list()
  note <- function(type, message) { log$sent[[length(log$sent) + 1L]] <- list(type = type, message = message); invisible(NULL) }
  unlockBinding("sendCustomMessage", s); s$sendCustomMessage <- note; lockBinding("sendCustomMessage", s)
  list(session = s, note = note, sent = function() log$sent)
}

# One line per message, as JSON (what the browser receives; eight decimals, so the line does not
# depend on the last digits of a device's measurements).
log_lines <- function(sent) vapply(sent, function(m) as.character(jsonlite::toJSON(m, auto_unbox = TRUE, digits = 8, null = "null")), character(1))

# The scripted session: the fixture with its two palettes and every panel, on a cache rendered for
# the test. Each act is named in the log, followed by the messages it caused and the key information.
domain_session_log <- function() {
  p <- mini_product_palettes(); red <- with_palette(p, "red")
  root <- tmp_folder("cache_domain_baseline")
  prerender_product(p, root = root, quiet = TRUE); prerender_product(red, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2)); jump <- shiny::reactiveVal(NULL)
  rec <- recording_session()
  # the module under its own name: an id the test session makes up counts the sessions of the run, and would not be the same from run to run
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = jump, root = root), session = rec$session, {
    act <- function(what, expr = NULL, wait = 150) {
      rec$note("act", what)
      force(expr); session$flushReact(); session$elapse(wait); session$flushReact()
      rec$note("key information", output[["info-box"]]$html)
    }
    act("the session starts on February 2024")
    act("the month goes to January 2024", month$yrmo("202401"))
    act("a second passes: the preload of the months around", wait = 1100)
    act("the palette goes to the red one", session$setInputs(palette_alt = TRUE))
    act("the series goes to the cells at or above 10k", session$setInputs(`series-metric` = "n_ge10k"))
    act("the month goes back to February 2024", month$yrmo("202402"))
    act("a pick on the series", session$setInputs(`series-pick` = 1))
    act("a click on a thumbnail", session$setInputs(`thumbs-click` = "202401"))
    act("a month the product lacks", month$yrmo("199001"))
    act("back to the first palette", session$setInputs(palette_alt = FALSE))
    act("February 2024 again, and a second passes", month$yrmo("202402"), wait = 1100)
    rec$note("jump", jump())
  })
  unlink(root, recursive = TRUE)
  log_lines(rec$sent())
}

test_that("a session that chooses no region sends the messages of before issue #19, one for one", {
  now <- domain_session_log()
  if (identical(Sys.getenv("WFS_PORTAL_BASELINE"), "write")) {
    dir.create(dirname(baseline_file), recursive = TRUE, showWarnings = FALSE)
    con <- file(baseline_file, open = "wb"); writeLines(now, con, sep = "\n", useBytes = TRUE); close(con)
    skip(sprintf("the baseline was written: %d lines", length(now)))
  }
  then <- readLines(baseline_file, warn = FALSE, encoding = "UTF-8")
  expect_gt(length(then), 50)
  expect_equal(length(now), length(then))
  # Act by act, the messages of an act sorted. Within one act their order is that in which shiny
  # invalidates the observers of a value, the string order of ids it counts up through the whole
  # run (Dependents$invalidate: values(sort = TRUE)), so it changes with the tests run before this
  # one; the browser's handlers do not depend on it, each message naming its own element.
  by_act <- function(x) { act <- cumsum(grepl("^\\{\"type\":\"act\"", x)); unname(unlist(lapply(split(x, act), function(g) c(g[1], sort(g[-1]))))) }
  a <- by_act(now); b <- by_act(then)
  n <- min(length(a), length(b)); first <- which(a[seq_len(n)] != b[seq_len(n)])[1]
  expect_true(is.na(first), info = if (is.na(first)) "" else sprintf("the first message that differs, the acts' messages sorted, is line %d\n  now:  %s\n  then: %s", first, substr(a[first], 1, 300), substr(b[first], 1, 300)))
  expect_identical(a, b)
  expect_identical(grep("^\\{\"type\":\"act\"", now, value = TRUE), grep("^\\{\"type\":\"act\"", then, value = TRUE))   # the acts themselves, in their order
  # what the log holds, so that an empty or a thin log cannot pass for the baseline
  types <- vapply(strsplit(then, "\"", fixed = TRUE), function(x) x[4], character(1))
  for (k in c("portal-img", "portal-map-grid", "portal-series", "preload", "key information", "act")) expect_true(k %in% types, info = k)
  expect_equal(sum(types == "act"), 11); expect_equal(sum(types == "portal-map-grid"), 2)   # the grid of the hover once in a session for each map: the Dashboard's and the Data Export page's
})

test_that("the images of the Dashboard's panels are the tags they were", {
  img <- function(id, kind) sprintf("<img id=\"%s-img\" class=\"panel-img panel-%s\" src=\"%s\" alt=\"\" draggable=\"false\"/>", id, kind, BLANK_IMG)
  expect_identical(as.character(mod_map_ui("mini-map")), img("mini-map", "main"))
  for (kind in c("hist", "dist", "samples")) expect_identical(as.character(mod_image_ui("mini-x", kind)), img("mini-x", kind))
  html <- as.character(mod_product_ui("mini", mini_product_palettes(), "landscape"))
  for (tag in c(img("mini-map", "main"), img("mini-bands", "hist"), img("mini-dist", "dist"), img("mini-samples", "samples"))) expect_true(grepl(tag, html, fixed = TRUE), info = tag)
  expect_match(html, "<div id=\"mini-series-wrap\" class=\"series-wrap\" data-input=\"mini-series-pick\">", fixed = TRUE)
  expect_match(html, "id=\"mini-info-box\"", fixed = TRUE); expect_match(html, "id=\"mini-thumbs-t1\" class=\"thumb-img\"", fixed = TRUE)
})
