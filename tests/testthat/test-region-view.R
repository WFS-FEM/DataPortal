# The regional view of the Dashboard (issue #19, step 3; R/region_view.R): the view of a region (its
# monthly table over the viewer months; none for the whole domain or a region that cannot be used),
# the lines of the region's count box and of its key information, each number worked out here from
# the product's values apart from the table, the measure of the map's own count box against the
# picture as drawn, the message that lays the region's box over it, and the product's module on
# shiny::testServer (the box and the key information follow the region and the month; a session
# that keeps the whole domain is sent nothing and reads the lines of before).
skip_if_not_installed("shiny")

mask30 <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")
test_box <- function(p) region_resolve(region_box(-82.9, -82.5, 26.25, 26.5), p)   # the data cells 8, 9, 10, 14, 15, 16 of the fixture
# the count box of a set of cells in a month, from the values themselves
box_lines_of <- function(p, cells, m) {
  v <- p$values[cells, m]; b <- p$style$bands
  k <- cut(v[v > 0], b$breaks, labels = FALSE, include.lowest = TRUE)
  c(sprintf("exposure %s %s", format(signif(sum(v), 3), big.mark = ",", trim = TRUE, scientific = FALSE), p$units), sprintf("%d positives", sum(v > 0)),
    sprintf("%d %s", tabulate(k, nbins = length(b$labels)), b$labels))
}

test_that("the view of a region is its monthly table over the viewer months; the whole domain and a refused region have none", {
  p <- square_product()
  expect_null(region_view(p, region_resolve(region_domain(), p)))
  expect_null(region_view(p, region_resolve(region_mask("", 30), p)))          # nothing drawn yet: refused
  expect_null(region_view(p, region_resolve(region_mask(mask30(1), 30), p)))   # land alone: refused
  expect_null(region_view(p, NULL))
  rr <- test_box(p); v <- region_view(p, rr)
  expect_equal(names(v), c("rr", "type", "label", "head", "name", "table", "samples"))   # the name and the samples: step 5 (test-region-panels.R)
  expect_equal(v$type, "box"); expect_equal(v$label, "the box 82.9W to 82.5W, 26.25N to 26.5N"); expect_equal(v$head, "In the box")
  tab <- monthly_table(p, rr, p$viewer_months)
  expect_identical(v$table[names(tab)], tab); expect_equal(v$table$yrmo, p$viewer_months); expect_equal(setdiff(names(v$table), names(tab)), "yrmo")
  expect_equal(v$rr$cells, c(8L, 9L, 10L, 14L, 15L, 16L))
  f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))
  expect_equal(f$type, "cells"); expect_equal(f$head, "In the drawn region"); expect_equal(f$label, "the drawn region of 3 cells"); expect_equal(f$table$n_cells, c(2L, 2L))
  # a box that spans the grid is a box (R2): it has a view, with the whole domain's numbers
  all <- region_view(p, region_resolve(region_box(-83, -82.25, 26, 26.625), p))
  expect_equal(all$type, "box"); expect_equal(all$table$exposure, p$summary$exposure[match(p$viewer_months, p$summary$yrmo)])
  # the row of a month; none for a month the product lacks
  expect_equal(view_row(v, "202402")$exposure, sum(p$values[rr$cells, "202402"])); expect_null(view_row(v, "199001")); expect_null(view_row(v, NA)); expect_null(view_row(NULL, "202402"))
})

test_that("the count box of a region has the lines of the map's own box, of the region's cells, under a heading that names the region", {
  p <- square_product(); st <- p$style
  v <- region_view(p, test_box(p))
  for (m in p$viewer_months) expect_equal(count_box_lines(v, m, st), c("In the box", box_lines_of(p, v$rr$cells, m)), info = m)
  expect_equal(count_box_lines(v, "202402", st)[2:3], c("exposure 5,560,000 cells/L", "5 positives"))
  f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))                # the land cell 7 and the data cells 8 and 9
  expect_equal(count_box_lines(f, "202402", st), c("In the drawn region", box_lines_of(p, c(8, 9), "202402")))
  expect_equal(count_box_lines(f, "202402", st)[2:5], c("exposure 5,500 cells/L", "2 positives", "1 <= 1k", "1 1k to 10k"))
  # the whole domain's cells give the lines of the picture's own box
  all <- region_view(p, region_resolve(region_box(-83, -82.25, 26, 26.625), p))
  for (m in p$viewer_months) expect_equal(count_box_lines(all, m, st)[-1], map_info_lines(p$summary[p$summary$yrmo == m, ], st), info = m)
  expect_null(count_box_lines(v, "199001", st)); expect_null(count_box_lines(NULL, "202402", st))
})

test_that("the key information of a region: eight lines, the region's numbers, and the two lines of the whole map marked as such", {
  p <- square_product(); rr <- test_box(p); v <- region_view(p, rr)
  row <- function(m) p$summary[p$summary$yrmo == m, ]
  whole <- info_lines_redtide(row("202402"), p)
  expect_identical(info_lines_redtide(row("202402"), p, NULL), whole)              # no view: the lines of before
  expect_equal(whole[1:2], c("Clipping method: VIIRS + hulls nearshore", "Nearshore hull fill: 2 cells (fit converged)")); expect_length(whole, 7)
  x <- info_lines_redtide(row("202402"), p, v)
  km2 <- p$cells$km2[rr$cells]; val <- p$values[rr$cells, "202402"]
  area <- function(th, name) sprintf("Area > %s: %s km2 (%d cells)", name, format(round(sum(km2[val >= th])), big.mark = ","), sum(val >= th))
  expect_equal(x, c(sprintf("Region: 6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N, %s km2", format(round(sum(km2)), big.mark = ",")),
                    "Maximum cell: 5M cells/L", area(1e4, "10k"), area(1e5, "100k"), area(1e6, "1M"), "Exposure rank: 1 of 2 months, in the region",
                    "Clipping method (whole map): VIIRS + hulls nearshore", "Nearshore hull fill (whole map): 2 cells (fit converged)"))
  expect_equal(x[3:5], c("Area > 10k: 52 km2 (3 cells)", "Area > 100k: 35 km2 (2 cells)", "Area > 1M: 17 km2 (1 cells)"))
  # a month that is zero in the region: no maximum, no rank, as the whole domain's box says of a zero map
  z <- info_lines_redtide(row("202401"), p, v)
  expect_length(z, 8); expect_equal(z[2], "Maximum cell: none (the region is zero everywhere)"); expect_equal(z[6], "Exposure rank: NA")
  expect_equal(z[7:8], sub(": ", " (whole map): ", info_lines_redtide(row("202401"), p)[1:2], fixed = TRUE))
  # a region that holds part of the bloom: its own maximum, areas and rank
  f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))
  y <- info_lines_redtide(row("202402"), p, f)
  expect_match(y[1], "^Region: 2 grid cells in the drawn region of 3 cells, [0-9,]+ km2$"); expect_equal(y[2], "Maximum cell: 5k cells/L")
  expect_equal(y[3:5], c("Area > 10k: 0 km2 (0 cells)", "Area > 100k: 0 km2 (0 cells)", "Area > 1M: 0 km2 (0 cells)"))
  # the box's module: the region's lines with a view, the lines of before without one or with the whole domain
  html_of <- function(view) {
    out <- NULL
    shiny::testServer(mod_info_server, args = list(id = "info", product = p, month = list(yrmo = shiny::reactiveVal("202402")), view = view), { out <<- output$box$html })
    out
  }
  before <- html_of(NULL)
  expect_identical(html_of(shiny::reactiveVal(NULL)), before)
  with <- html_of(shiny::reactiveVal(v))
  expect_match(with, "<span class=\"info-key\">Region:</span>", fixed = TRUE); expect_match(with, "<span class=\"info-key\">Clipping method (whole map):</span>", fixed = TRUE)
  expect_equal(lengths(regmatches(with, gregexpr("class=\"info-line\"", with, fixed = TRUE))), 8L); expect_equal(lengths(regmatches(before, gregexpr("class=\"info-line\"", before, fixed = TRUE))), 7L)
})

# the pixels of a drawn main panel that are text: dark in every channel, inside the map's frame
ink_of <- function(p, m) {
  skip_if_not_installed("png")
  sz <- panel_size(p, "main"); f <- tempfile(fileext = ".png"); on.exit(unlink(f))
  render_png(f, sz$w, sz$h, sz$res, draw_panel(p, "main", m))
  x <- png::readPNG(f); g <- measure_map_region(p)
  dark <- x[, , 1] < 0.35 & x[, , 2] < 0.35 & x[, , 3] < 0.35
  cols <- seq(ceiling(g$plt[1] * sz$w) + 4, floor(g$plt[2] * sz$w) - 4); rows <- seq(ceiling((1 - g$plt[4]) * sz$h) + 4, floor((1 - g$plt[3]) * sz$h) - 4)
  at <- which(dark[rows, cols], arr.ind = TRUE)
  list(x = (range(at[, 2]) + cols[1] - 1) / sz$w, y = (range(at[, 1]) + rows[1] - 1) / sz$h, n = nrow(at))   # the ink's extent as fractions of the image, pixel edges within a pixel
}

test_that("the measure of the map's count box holds the text of the picture as drawn, in the fixture and in the real maps", {
  p <- square_product(); sz <- panel_size(p, "main")
  b <- measure_info_box(p)
  expect_equal(names(b), c("left", "right", "top", "bottom", "text_left", "first", "pitch", "font", "lines", "months", "at"))
  expect_equal(b$lines, 7L); expect_equal(b$months, 2L); expect_equal(b$at, "prerender"); expect_equal(measure_info_box(p, at = "start")$at, "start")
  expect_true(b$left > 0 && b$left < b$text_left && b$text_left < b$right && b$right < 1 && b$top > 0 && b$top < b$first && b$first < b$bottom && b$bottom < 1)
  expect_equal(b$font, p$style$text$cex_info * 12 * sz$res / 72)                       # the size of the picture's text, in its pixels
  last <- b$first + (b$lines - 1) * b$pitch                                            # the middle of the last line: inside the box, less than a line and a half above its foot
  expect_true(last < b$bottom && b$bottom - last < 1.5 * b$pitch); expect_true(b$first - b$top < 1.5 * b$pitch)
  px <- 1.5 / sz$w                                                                      # a pixel and a half: the edges of the ink are read to the pixel
  for (m in p$viewer_months) {
    ink <- ink_of(p, m)
    expect_gt(ink$n, 500)                                                               # the box's text, and nothing else that dark inside the map's frame
    expect_true(ink$x[1] >= b$text_left - px && ink$x[2] <= b$right && ink$y[1] >= b$top && ink$y[2] <= b$bottom, info = m)
    expect_lt(abs(ink$x[1] - b$text_left), 6 / sz$w)                                    # the text starts where the measure says
    expect_true(ink$y[1] < b$first && ink$y[2] > b$first + (b$lines - 1.5) * b$pitch, info = m)   # from the first line to the last
  }
  # the real maps: the month whose box is the widest of the record, and the last month
  r <- real_product(); rz <- panel_size(r, "main")
  rb <- measure_info_box(r)
  expect_equal(rb$months, length(r$viewer_months)); expect_equal(rb$lines, 7L)
  for (m in c("198811", r$viewer_months[length(r$viewer_months)])) {
    ink <- ink_of(r, m)
    expect_true(ink$x[1] >= rb$text_left - 1.5 / rz$w && ink$x[2] <= rb$right && ink$y[1] >= rb$top && ink$y[2] <= rb$bottom, info = m)
  }
  expect_gt(ink_of(r, "198811")$x[2], rb$right - 40 / rz$w)                            # the widest month fills the box's width
})

test_that("the message lays the region's box over the picture's, one line taller for the heading, or hides it", {
  p <- square_product(); v <- region_view(p, test_box(p))
  geo <- c(measure_map_region(p), list(info = measure_info_box(p))); b <- geo$info
  m <- count_box_message(p, v, "202402", geo, "mini-map-count")
  expect_equal(names(m), c("id", "show", "lines", "left", "top", "width", "height", "pad_left", "pad_top", "font", "pitch"))
  expect_equal(m$id, "mini-map-count"); expect_true(m$show); expect_equal(as.character(m$lines), count_box_lines(v, "202402", p$style)); expect_s3_class(m$lines, "AsIs")
  # it covers the picture's box: the same left edge and width, down to its foot, and one line higher
  expect_equal(m$left, b$left); expect_equal(m$width, b$right - b$left); expect_equal(m$top + m$height, b$bottom); expect_lt(m$top, b$top)
  # the heading on the line above the picture's first line: the picture's lines keep their places
  expect_equal(m$top + m$pad_top / geo$h + 1.5 * b$pitch, b$first); expect_equal(m$pitch, b$pitch * geo$h); expect_equal(m$font, b$font)
  expect_equal(m$pad_left, (b$text_left - b$left) * geo$w)
  # a box in the upper half of the picture: the heading takes the first line, the others one lower, and the box grows downward
  up <- geo; d <- b$top - 0.05; for (k in c("top", "bottom", "first")) up$info[[k]] <- b[[k]] - d
  u <- count_box_message(p, v, "202402", up, "x")
  expect_equal(u$top, up$info$top); expect_equal(u$top + u$pad_top / geo$h + 0.5 * b$pitch, up$info$first); expect_gt(u$top + u$height, up$info$bottom)
  # measured by the app and not by the pre-render: a margin for fonts that differ
  st <- geo; st$info$at <- "start"; s <- count_box_message(p, v, "202402", st, "x")
  expect_equal(s$width, 1.1 * m$width); expect_equal(s$top, m$top - b$pitch / 3); expect_equal(s$height, m$height + 2 * b$pitch / 3)
  # hidden: the whole domain, a month the product lacks, a geometry without the box
  for (h in list(count_box_message(p, NULL, "202402", geo, "x"), count_box_message(p, v, "199001", geo, "x"), count_box_message(p, v, "202402", geo[c("plt", "usr", "w", "h")], "x")))
    expect_equal(h, list(id = "x", show = FALSE))
})

test_that("the pre-render writes the count box into the map's geometry, and a cache built before gets it at the first read", {
  skip_if_not_installed("png")
  p <- square_product()
  root <- tmp_folder("cache_region_view_geometry")
  prerender_product(p, root = root, quiet = TRUE)
  f <- file.path(cache_dir(p, root), "map_geometry.json")
  geo <- map_region(p, root)
  expect_equal(names(geo), c("plt", "usr", "w", "h", "info")); expect_equal(geo$info$at, "prerender")
  expect_equal(geo$info[names(geo$info) != "at"], measure_info_box(p)[names(geo$info) != "at"]); expect_equal(geo[c("plt", "usr", "w", "h")], measure_map_region(p))
  # a cache of before this issue: its file holds the plot region alone; the box is measured at the first read, marked as the app's, and kept in the file
  write_json_lf(measure_map_region(p), f)
  expect_null(jsonlite::fromJSON(f)$info)
  old <- map_region(p, root)
  expect_equal(old$info$at, "start"); expect_equal(old[c("plt", "usr", "w", "h")], geo[c("plt", "usr", "w", "h")]); expect_equal(old$info$right, geo$info$right)
  expect_equal(jsonlite::fromJSON(f)$info$at, "start"); expect_equal(map_region(p, root), old)
  # no file at all: both are measured and written
  unlink(f); fresh <- map_region(p, root)
  expect_true(file.exists(f)); expect_equal(fresh$info$at, "start"); expect_equal(fresh$plt, geo$plt)
  # the next pre-render writes its own measure again
  prerender_product(p, root = root, quiet = TRUE)
  expect_equal(map_region(p, root)$info$at, "prerender")
  unlink(root, recursive = TRUE)
})

test_that("on the Dashboard the count box and the key information follow the region and the month, and the whole domain is as before", {
  skip_if_not_installed("png")
  p <- square_product(); st <- p$style
  root <- tmp_folder("cache_region_view_module")
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  nav <- shiny::reactiveVal("mini")
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root, nav = nav), {
    session$flushReact()
    box <- function() session$userData$panel_msgs[["mini-map-count"]]
    forget <- function() session$userData$panel_msgs[["mini-map-count"]] <- NULL   # so that a message sent again would show
    to <- function(m) { month$yrmo(m); session$flushReact(); session$elapse(150); session$flushReact() }   # the panels follow at their pace
    info <- function() output[["info-box"]]$html
    whole <- info()
    expect_equal(lengths(regmatches(whole, gregexpr("class=\"info-line\"", whole, fixed = TRUE))), 7L); expect_false(grepl("Region:", whole, fixed = TRUE))
    # the whole domain: no count box message, at the start or at a month change
    expect_null(box()); to("202401"); to("202402"); expect_null(box())
    # a box: its count box for the month shown, in the place of the picture's, and its key information
    session$setInputs(`region-region` = "box", `region-west` = -82.9, `region-east` = -82.5, `region-south` = 26.25, `region-north` = 26.5)
    expect_equal(box()[[1]], "portal-count"); expect_true(box()$show)
    expect_equal(as.character(box()$lines), c("In the box", box_lines_of(p, c(8, 9, 10, 14, 15, 16), "202402")))
    geo <- map_region(p, root); expect_equal(box()$left, geo$info$left); expect_equal(box()$font, geo$info$font)
    expect_match(info(), "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N", fixed = TRUE); expect_match(info(), "Exposure rank:</span>\\s*1 of 2 months, in the region")
    expect_equal(lengths(regmatches(info(), gregexpr("class=\"info-line\"", info(), fixed = TRUE))), 8L)
    # the month changes: the box and the key information are the new month's
    forget(); to("202401")
    expect_equal(as.character(box()$lines), c("In the box", box_lines_of(p, c(8, 9, 10, 14, 15, 16), "202401"))); expect_match(info(), "Maximum cell:</span>\\s*none \\(the region is zero everywhere\\)")
    # a month the product lacks: the box is hidden, and comes back with the next month
    to("199001"); expect_false(box()$show); expect_match(info(), "no month", fixed = TRUE)
    to("202402"); expect_true(box()$show)
    # a drawn region
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(7, 8, 9)))
    expect_equal(as.character(box()$lines), c("In the drawn region", box_lines_of(p, c(8, 9), "202402"))); expect_match(info(), "2 grid cells in the drawn region of 3 cells", fixed = TRUE)
    # a region that cannot be used: the box is hidden once, the key information is the whole domain's, and a month change sends no box
    session$setInputs(`region-cells` = "")
    expect_false(box()$show); expect_identical(info(), whole)
    forget(); to("202401"); to("202402"); expect_null(box())
    # another page shows: a region set there sends no box; it comes on the way back
    nav(data_nav_value(p)); session$flushReact()
    session$setInputs(`region-region` = "box")
    expect_null(box())
    nav("mini"); session$flushReact()
    expect_true(box()$show); expect_equal(as.character(box()$lines)[1], "In the box")
    # back to the whole domain: hidden once, then nothing, and the lines of before
    session$setInputs(`region-region` = "domain")
    expect_false(box()$show); expect_identical(info(), whole)
    forget(); to("202401"); expect_null(box())
  })
  unlink(root, recursive = TRUE)
})

test_that("the script writes the count box it is told and the stylesheet gives it the picture's text size", {
  js <- readLines(file.path(portal_root, "www", "regionview.js"), warn = FALSE); js <- js[!grepl("^\\s*//", js)]
  has <- function(x, s) any(grepl(s, x, fixed = TRUE))
  for (s in c("Shiny.addCustomMessageHandler(\"portal-count\"", "if (!msg.show) { el.hidden = true; return; }", "line.textContent = lines[i]", "--count-font", "--count-pitch", "--count-pad-left", "--count-pad-top", "el.style.minWidth"))
    expect_true(has(js, s), info = s)
  expect_false(has(js, "innerHTML"))                                           # text, never markup
  css <- readLines(file.path(portal_root, "www", "portal.css"), warn = FALSE)
  expect_true(has(css, "font-size: calc(var(--map-px, 1px) * var(--count-font, 31))")); expect_true(has(css, ".map-count[hidden] { display: none; }"))
  expect_true(has(css, ".map-count { position: absolute; z-index: 1;"))        # above the veil and the lines of the graticule
  src <- readLines(file.path(portal_root, "R", "region_view.R")); code <- src[!grepl("^\\s*#", src)]
  expect_false(any(grepl("update[A-Za-z]*Input|plot\\(|png::", code)))            # the view sets no input; the count box and the key information draw nothing
  expect_equal(sum(grepl("render_png", code, fixed = TRUE)), 2L)                # two kinds of picture are drawn for a region: its series (step 4; test-region-series.R) and the frames of its three panels (step 5; test-region-panels.R)
})
