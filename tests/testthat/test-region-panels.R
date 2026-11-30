# The region's class histogram, value histogram and samples panel on the Dashboard (issue #19,
# step 5): the titles, the pictures against the plot functions fed by hand, the region's outline on
# the samples panel, the frames in the session's store, what an image is told at the panels' pace
# (the frame, a mark that it waits, or the cache's picture as before), and the product's module on
# shiny::testServer with the mock clock: nothing is drawn while the month or the region moves or
# the months play; the frames come when they have stood still; a month seen before shows at once;
# a palette change draws the value histogram alone; the whole domain is as before.
skip_if_not_installed("shiny")
skip_if_not_installed("png")

mask30 <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")
test_box <- function(p) region_resolve(region_box(-82.9, -82.5, 26.25, 26.5), p)   # the data cells 8, 9, 10, 14, 15, 16 of the square fixture
fake_session <- function() { e <- new.env(); e$ended <- list(); list(onSessionEnded = function(f) e$ended[[length(e$ended) + 1]] <- f, end = function() for (f in e$ended) f()) }
shot <- function(p, kind, expr) {
  sz <- panel_size(p, kind); f <- tempfile(fileext = ".png"); on.exit(unlink(f))
  render_png(f, sz$w, sz$h, sz$res, expr)
  png::readPNG(f)
}

test_that("the view names the region for its panels and holds its samples by month, the rows its table counts", {
  p <- square_product(); vm <- p$viewer_months
  v <- region_view(p, test_box(p)); f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))
  expect_equal(v$name, "Box"); expect_equal(f$name, "Drawn region")
  expect_equal(names(v$samples), vm)
  for (m in vm) {
    expect_equal(v$samples[[m]], region_samples(v$rr, p, m), info = m)
    expect_equal(length(v$samples[[m]]), v$table$n_samples[v$table$yrmo == m], info = m)
    expect_equal(length(f$samples[[m]]), f$table$n_samples[f$table$yrmo == m], info = m)
  }
  expect_gt(sum(lengths(v$samples)), 0)
  q <- p; q$samples <- NULL
  expect_null(region_view(q, test_box(q))$samples)
})

test_that("the titles of a region's panels name the region, and a title wider than its picture is made to fit", {
  p <- square_product(); v <- region_view(p, test_box(p)); f <- region_view(p, region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p))
  expect_equal(region_panel_title(p, v, "hist", "202402"), "Box: grid cells by class, cells/L")
  expect_equal(region_panel_title(p, v, "dist", "202402"), "Box: grid cells by value")
  expect_equal(region_panel_title(p, v, "samples", "202402"), "Box: FWC samples, February 2024")
  expect_equal(region_panel_title(p, f, "hist", "202402"), "Drawn region: grid cells by class, cells/L")
  expect_equal(region_panel_title(p, f, "samples", "202401"), "Drawn region: FWC samples, January 2024")
  expect_error(region_panel_title(p, v, "main", "202402"), "No panel of a region")
  # on the class histogram's picture: a short title keeps the style's size; a long one is made smaller, to the room about the plot region's middle
  cex <- p$style$text$cex_main; got <- NULL; room <- NULL; wide <- NULL
  invisible(shot(p, "hist", { par(mar = PANEL_MAR$hist); plot.new()
    got <- c(title_cex("Short", cex), title_cex("Drawn region: grid cells by class, cells/L", cex))
    mid <- mean(par("plt")[1:2]); room <- 0.96 * 2 * min(mid, 1 - mid) * par("din")[1]
    wide <- strwidth("Drawn region: grid cells by class, cells/L", units = "inches", cex = got[2], font = 2) }))
  expect_equal(got[1], cex); expect_lt(got[2], cex); expect_lt(abs(wide - room), 0.02)   # within a fiftieth of an inch: a font's width does not scale exactly with its size
})

test_that("a region's class histogram and samples panel are the cache's plot functions with the region's numbers", {
  p <- square_product(); st <- p$style; m <- "202402"
  v <- region_view(p, region_resolve(region_mask(mask30(c(8, 9)), 30), p)); row <- view_row(v, m)
  # the class histogram: the counts of the region's cells by class, worked out here from the values
  x <- p$values[c(8, 9), m]; b <- st$bands
  by_hand <- row; by_hand[b$columns] <- as.list(tabulate(cut(x[x > 0], b$breaks, labels = FALSE, include.lowest = TRUE), nbins = length(b$columns)))
  expect_equal(as.integer(row[b$columns]), as.integer(by_hand[b$columns]))
  title <- "Drawn region: grid cells by class, cells/L"
  pic <- shot(p, "hist", draw_region_panel(p, v, "hist", m))
  expect_identical(pic, shot(p, "hist", { par(mar = PANEL_MAR$hist); draw_bands(by_hand, st, main = title, cex_main = title_cex(title, st$text$cex_main)) }))
  expect_false(identical(pic, shot(p, "hist", draw_panel(p, "hist", m))))                       # not the whole domain's
  # a box that spans the grid has the whole domain's counts: its histogram is the whole domain's under another title
  all <- region_view(p, region_resolve(region_box(-83, -82.25, 26, 26.625), p))
  whole <- p$summary[p$summary$yrmo == m, ]; t2 <- "Box: grid cells by class, cells/L"
  expect_identical(shot(p, "hist", draw_region_panel(p, all, "hist", m)), shot(p, "hist", { par(mar = PANEL_MAR$hist); draw_bands(whole, st, main = t2, cex_main = title_cex(t2, st$text$cex_main)) }))
  # the samples panel: the samples the region holds, its counts in the legend, its outline on the map
  t3 <- "Drawn region: FWC samples, February 2024"
  pts <- p$samples[region_samples(v$rr, p, m), , drop = FALSE]
  s <- shot(p, "samples", draw_region_panel(p, v, "samples", m))
  expect_identical(s, shot(p, "samples", { par(mar = PANEL_MAR$samples); draw_samples(if (nrow(pts)) pts else NULL, p$geometry, st, main = t3, row = row, cex_main = title_cex(t3, st$text$cex_main)); draw_region_outline(p, v) }))
  expect_false(identical(s, shot(p, "samples", draw_panel(p, "samples", m))))
  # a month without a sample in the region says so, with the outline
  none <- region_view(p, region_resolve(region_mask(mask30(30), 30), p))
  if (!is.null(none) && none$table$n_samples[none$table$yrmo == m] == 0) {
    t4 <- "Drawn region: FWC samples, February 2024"
    expect_identical(shot(p, "samples", draw_region_panel(p, none, "samples", m)),
                     shot(p, "samples", { par(mar = PANEL_MAR$samples); draw_samples(NULL, p$geometry, st, main = t4, row = view_row(none, m), cex_main = title_cex(t4, st$text$cex_main)); draw_region_outline(p, none) }))
  }
  # a month the product lacks, and a kind that is not a region's
  expect_error(shot(p, "hist", draw_region_panel(p, v, "hist", "199001")), "No month"); expect_error(shot(p, "main", draw_region_panel(p, v, "main", m)), "No panel of a region")
})

test_that("a region's value histogram counts the region's cells, in the palette shown", {
  p <- mini_product_palettes(); st <- p$style; m <- "202402"
  v <- region_view(p, region_resolve(region_mask(mask30(c(8, 9, 10)), 30), p))
  x <- rep(NA_real_, nrow(p$values)); x[c(8, 9, 10)] <- p$values[c(8, 9, 10), m]
  title <- "Drawn region: grid cells by value"
  pic <- shot(p, "dist", draw_region_panel(p, v, "dist", m))
  expect_identical(pic, shot(p, "dist", { par(mar = PANEL_MAR$dist); draw_dist(x, p$palette, st, main = title, cex_main = title_cex(title, st$text$cex_main)) }))
  expect_false(identical(pic, shot(p, "dist", draw_panel(p, "dist", m))))
  red <- with_palette(p, "red")
  expect_false(identical(shot(red, "dist", draw_region_panel(red, v, "dist", m)), pic))        # the bars take the palette's colors
})

test_that("the region's outline on the samples panel is the box as typed, or the edge of the cells a drawn region lists", {
  p <- square_product(); sz <- panel_size(p, "samples")
  usr <- NULL; plt <- NULL
  ink <- function(view) {
    x <- shot(p, "samples", { par(mar = PANEL_MAR$samples); map_frame(p$geometry); usr <<- par("usr"); plt <<- par("plt"); draw_region_outline(p, view) })
    which(x[, , 1] < 0.5, arr.ind = TRUE)                                    # the dark pixels: row (from the top), column
  }
  px <- function(lon) (plt[1] + (lon - usr[1]) / (usr[2] - usr[1]) * (plt[2] - plt[1])) * sz$w
  py <- function(lat) (1 - (plt[3] + (lat - usr[3]) / (usr[4] - usr[3]) * (plt[4] - plt[3]))) * sz$h
  near <- function(a, b) expect_lt(abs(a - b), 2.5)
  # a box: the rectangle of its four edges as typed, which fall inside cells here
  at <- ink(region_view(p, region_resolve(region_box(-82.9, -82.5, 26.25, 26.5), p)))
  expect_gt(nrow(at), 100)
  near(min(at[, 2]), px(-82.9)); near(max(at[, 2]), px(-82.5)); near(min(at[, 1]), py(26.5)); near(max(at[, 1]), py(26.25))
  # a drawn region of two cells side by side (8 and 9: row 2, columns 2 and 3): one rectangle two cells wide, no line between the two
  at <- ink(region_view(p, region_resolve(region_mask(mask30(c(8, 9)), 30), p)))
  e <- p$grid$extent; cw <- (e[2] - e[1]) / 6; ch <- (e[4] - e[3]) / 5
  near(min(at[, 2]), px(e[1] + 1 * cw)); near(max(at[, 2]), px(e[1] + 3 * cw)); near(min(at[, 1]), py(e[4] - 1 * ch)); near(max(at[, 1]), py(e[4] - 2 * ch))
  shared <- round(px(e[1] + 2 * cw)); inner <- at[abs(at[, 2] - shared) <= 1 & at[, 1] > py(e[4] - 1 * ch) + 4 & at[, 1] < py(e[4] - 2 * ch) - 4, , drop = FALSE]
  expect_equal(nrow(inner), 0L)
  # two cells that touch at a corner (8 and 15: row 2 column 2, row 3 column 3): two squares, the outline through the corner
  at <- ink(region_view(p, region_resolve(region_mask(mask30(c(8, 15)), 30), p)))
  near(min(at[, 2]), px(e[1] + 1 * cw)); near(max(at[, 2]), px(e[1] + 3 * cw)); near(min(at[, 1]), py(e[4] - 1 * ch)); near(max(at[, 1]), py(e[4] - 3 * ch))
  # a region at the grid's corner draws the grid's own edges
  at <- ink(region_view(p, region_resolve(region_mask(mask30(c(1, 2, 7, 8)), 30), p)))
  near(min(at[, 2]), px(e[1])); near(min(at[, 1]), py(e[4]))
})

test_that("a region's frame is drawn once into the session's store, at the size of the cache's panel", {
  p <- mini_product_palettes(); root <- tempfile("store"); s <- fake_session(); store <- region_store(s, root)
  v <- region_view(p, region_resolve(region_mask(mask30(c(8, 9, 10)), 30), p)); red <- with_palette(p, "red")
  expect_equal(region_frame_name(p, "hist", "202402"), "hist_202402.png"); expect_equal(region_frame_name(p, "samples", "202401"), "samples_202401.png")
  expect_equal(region_frame_name(p, "dist", "202402"), sprintf("dist_%s_202402.png", p$key)); expect_false(identical(region_frame_name(red, "dist", "202402"), region_frame_name(p, "dist", "202402")))
  expect_equal(region_frame_name(red, "hist", "202402"), "hist_202402.png")                    # the class histogram does not change with the palette
  expect_equal(unname(REGION_PANEL_KINDS), c("hist", "dist", "samples")); expect_equal(names(REGION_PANEL_KINDS), c("bands", "dist", "samples"))
  for (kind in REGION_PANEL_KINDS) {
    expect_false(region_frame_drawn(p, v, kind, "202402", store))
    f <- region_frame(p, v, kind, "202402", store)
    file <- file.path(store$home, "r1", region_frame_name(p, kind, "202402")); sz <- panel_size(p, kind)
    expect_equal(f$src, sprintf("regional/%s/r1/%s", basename(store$home), region_frame_name(p, kind, "202402"))); expect_true(file.exists(file))
    expect_equal(dim(png::readPNG(file))[1:2], c(sz$h, sz$w)); expect_identical(png::readPNG(file), shot(p, kind, draw_region_panel(p, v, kind, "202402")))
    expect_equal(f$alt, sprintf("%s, February 2024, the drawn region of 3 cells", kind)); expect_equal(f$title, "February 2024")
    expect_true(region_frame_drawn(p, v, kind, "202402", store)); expect_false(region_frame_drawn(p, v, kind, "202401", store))
    writeLines("kept", file)
    expect_identical(region_frame(p, v, kind, "202402", store), f); expect_equal(readLines(file), "kept")   # asked again: not drawn again
  }
  expect_false(region_frame_drawn(red, v, "dist", "202402", store)); expect_true(region_frame_drawn(red, v, "hist", "202402", store))
  s$end(); unlink(root, recursive = TRUE)
})

test_that("an image is told the region's frame, or that it waits, once; without a region it is told what it was told before", {
  p <- square_product(); root <- tempfile("store"); s <- fake_session(); store <- region_store(s, root)
  v <- region_view(p, test_box(p)); now <- NULL
  frames <- region_frames(function() now, store, REGION_PANEL_KINDS[c("bands", "samples")])
  plain <- function() list(id = "x", src = "cache/hist/202402.png", alt = "a", title = "t")
  # the whole domain: the message of before, untouched
  expect_identical(frames$message("hist", p, "202402", "x", plain), plain())
  # a region whose frame is not drawn: the image is marked as waiting once, then nothing is sent for it
  now <- v
  expect_equal(frames$message("hist", p, "202402", "x", plain), list(id = "x", wait = TRUE))
  expect_null(frames$message("hist", p, "202401", "x", plain)); expect_null(frames$message("hist", p, "202402", "x", plain))
  expect_equal(unname(frames$waiting()), c(TRUE, FALSE))
  expect_false(dir.exists(file.path(store$home, "r1")) && length(list.files(file.path(store$home, "r1"))) > 0)   # asking draws nothing
  # the drawer draws what the month lacks and sends each frame, with the mark taken off
  sent <- list()
  n <- frames$draw(v, function(kind) p, "202402", function(module, msg) sent[[module]] <<- msg)
  expect_equal(n, 2L); expect_equal(names(sent), c("bands", "samples"))
  expect_match(sent$bands$src, "/r1/hist_202402.png", fixed = TRUE); expect_false(sent$bands$wait); expect_match(sent$samples$src, "/r1/samples_202402.png", fixed = TRUE)
  expect_equal(unname(frames$waiting()), c(FALSE, FALSE))
  expect_equal(frames$draw(v, function(kind) p, "202402", function(module, msg) stop("drawn again")), 0L)      # nothing lacks: nothing drawn or sent
  expect_equal(frames$draw(NULL, function(kind) p, "202402", function(module, msg) stop("no view")), 0L); expect_equal(frames$draw(v, function(kind) p, "199001", function(module, msg) stop("no month")), 0L)
  # a month whose frame is drawn: its picture at once, not waiting
  got <- frames$message("hist", p, "202402", "x", plain)
  expect_equal(got$id, "x"); expect_match(got$src, "/r1/hist_202402.png", fixed = TRUE); expect_false(got$wait); expect_equal(got$title, "February 2024")
  # a month the product lacks: the message of before
  expect_identical(frames$message("hist", p, "199001", "x", plain), plain())
  # the view goes while an image waits: the message of before, and the mark taken off, once
  expect_equal(frames$message("samples", p, "202401", "y", plain), list(id = "y", wait = TRUE))
  now <- NULL
  expect_identical(frames$message("samples", p, "202401", "y", plain), c(plain(), list(wait = FALSE)))
  expect_identical(frames$message("samples", p, "202401", "y", plain), plain())
  s$end(); unlink(root, recursive = TRUE)
})

test_that("on the Dashboard a region's panels are drawn when the month and the region have stood still, and not while the months play", {
  p <- mini_product_palettes(); root <- tmp_folder("cache_region_panels")
  for (nm in palette_names(p)) prerender_product(with_palette(p, nm), root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2L)); nav <- shiny::reactiveVal("mini"); playing <- shiny::reactiveVal(FALSE)
  disk <- function(src) file.path(region_store_root(), sub("^regional/", "", src))
  home <- NULL
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root, nav = nav, playing = playing), {
    session$flushReact()
    img <- function(k) session$userData$panel_msgs[[sprintf("mini-%s-img", k)]]
    forget <- function() for (k in c("bands", "dist", "samples")) session$userData$panel_msgs[[sprintf("mini-%s-img", k)]] <- NULL
    to <- function(m) { month$yrmo(m); session$flushReact(); session$elapse(150); session$flushReact() }   # the panels follow at their pace
    rest <- function(ms = 300) { session$elapse(ms); session$flushReact() }                                 # the month and the region stand still
    red <- with_palette(p, "red")
    # the whole domain: the cache's pictures, with no word about waiting
    whole <- lapply(c(bands = "bands", dist = "dist", samples = "samples"), img)
    expect_equal(whole$bands$src, cache_url(p, "hist", "202402")); expect_equal(whole$dist$src, cache_url(p, "dist", "202402")); expect_equal(whole$samples$src, cache_url(p, "samples", "202402"))
    for (k in names(whole)) expect_false("wait" %in% names(whole[[k]]), info = k)
    rest(); for (k in names(whole)) expect_identical(img(k), whole[[k]], info = k)
    # a region: the three images are marked as waiting, and nothing is drawn yet
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(8, 9, 10)))
    for (k in names(whole)) expect_equal(img(k)[-1], list(id = sprintf("mini-%s-img", k), wait = TRUE), info = k)
    home <<- dirname(dirname(disk(session$userData$panel_msgs[["mini-series-wrap"]]$src)))
    expect_length(list.files(file.path(home, "r1"), pattern = "^(hist|dist|samples)_"), 0L)
    # a quarter of a second later, and not before, the frames of the month are drawn and sent
    rest(200)
    expect_length(list.files(file.path(home, "r1"), pattern = "^(hist|dist|samples)_"), 0L); for (k in names(whole)) expect_true(img(k)$wait, info = k)
    rest(60)
    expect_match(img("bands")$src, "^regional/[^/]+/r1/hist_202402[.]png$"); expect_match(img("samples")$src, "^regional/[^/]+/r1/samples_202402[.]png$")
    expect_equal(basename(img("dist")$src), sprintf("dist_%s_202402.png", p$key))
    for (k in names(whole)) { expect_false(img(k)$wait, info = k); expect_true(file.exists(disk(img(k)$src)), info = k); expect_equal(img(k)$title, "February 2024", info = k) }
    expect_equal(sort(list.files(file.path(home, "r1"), pattern = "^(hist|dist|samples)_")), sort(c("hist_202402.png", "samples_202402.png", sprintf("dist_%s_202402.png", p$key))))
    first <- lapply(c(bands = "bands", dist = "dist", samples = "samples"), img)
    for (k in names(first)) writeLines("kept", disk(first[[k]]$src))
    # the month moves and comes back before it has stood still: the other month is marked, never drawn, and the month seen before shows at once
    to("202401")
    for (k in names(whole)) expect_equal(img(k)[-1], list(id = sprintf("mini-%s-img", k), wait = TRUE), info = k)
    to("202402")
    for (k in names(whole)) { expect_equal(img(k)$src, first[[k]]$src, info = k); expect_false(img(k)$wait, info = k) }
    rest()
    expect_length(list.files(file.path(home, "r1"), pattern = "202401"), 0L)
    for (k in names(first)) expect_equal(readLines(disk(first[[k]]$src)), "kept", info = k)             # not drawn again
    # the months play: a month change marks the images once and draws nothing, however long it lasts; the frames come when the play stops
    playing(TRUE); session$flushReact()
    forget(); to("202401")
    for (k in names(whole)) expect_true(img(k)$wait, info = k)
    rest(2000)
    expect_length(list.files(file.path(home, "r1"), pattern = "202401"), 0L)
    forget(); rest(500)
    for (k in names(whole)) expect_null(img(k), info = k)                                               # marked once: nothing is sent again while the play goes on
    to("202402"); for (k in names(whole)) { expect_equal(img(k)$src, first[[k]]$src, info = k); expect_false(img(k)$wait, info = k) }   # a month drawn before shows during the play too
    to("202401"); for (k in names(whole)) expect_true(img(k)$wait, info = k)
    rest(1000); expect_length(list.files(file.path(home, "r1"), pattern = "202401"), 0L)
    playing(FALSE); session$flushReact(); rest()
    expect_match(img("bands")$src, "/r1/hist_202401[.]png$"); expect_match(img("samples")$src, "/r1/samples_202401[.]png$"); expect_equal(basename(img("dist")$src), sprintf("dist_%s_202401.png", p$key))
    for (k in names(whole)) expect_false(img(k)$wait, info = k)
    # the palette changes while the month and the region stand still: the value histogram is drawn alone, at once; the two others are not touched
    for (k in c("bands", "samples")) writeLines("kept", disk(img(k)$src))
    before <- lapply(c(bands = "bands", samples = "samples"), img); forget()
    session$setInputs(palette_alt = TRUE); session$flushReact()
    expect_equal(basename(img("dist")$src), sprintf("dist_%s_202401.png", red$key)); expect_false(img("dist")$wait); expect_true(file.exists(disk(img("dist")$src)))
    expect_null(img("bands")); expect_null(img("samples"))
    rest()
    expect_null(img("bands")); expect_null(img("samples"))
    for (k in names(before)) expect_equal(readLines(disk(before[[k]]$src)), "kept", info = k)
    session$setInputs(palette_alt = FALSE); session$flushReact()
    expect_equal(basename(img("dist")$src), sprintf("dist_%s_202401.png", p$key)); expect_false(img("dist")$wait)   # the first palette's frame is there: at once
    # three regions one after the other, faster than they settle: the frames of the last alone are drawn
    session$setInputs(`region-cells` = mask30(c(8, 9)))
    session$elapse(100); session$setInputs(`region-cells` = mask30(c(8, 9, 14)))
    session$elapse(100); session$setInputs(`region-cells` = mask30(c(8, 9, 14, 15)))
    for (k in names(whole)) expect_true(img(k)$wait, info = k)
    rest()
    folders <- list.files(home)
    last <- sub("^regional/[^/]+/(r[0-9]+)/.*$", "\\1", img("bands")$src)
    expect_equal(last, sprintf("r%d", max(as.integer(sub("^r", "", folders)))))
    for (f in setdiff(folders, last)) expect_length(list.files(file.path(home, f), pattern = "^(hist|dist|samples)_"), 0L)
    expect_length(list.files(file.path(home, last), pattern = "^(hist|dist|samples)_"), 3L)
    # a month the product lacks: the blank of before; and the frames again with the next month
    to("199001")
    for (k in names(whole)) expect_equal(img(k)$src, BLANK_IMG, info = k)
    to("202401"); for (k in names(whole)) expect_match(img(k)$src, sprintf("/%s/", last), fixed = TRUE, info = k)
    # another page shows: the whole domain's pictures behind it, nothing drawn for a region set there; the region's on the way back
    nav(data_nav_value(p)); session$flushReact()
    for (k in names(whole)) expect_match(img(k)$src, "^cache/", info = k)
    session$setInputs(`region-cells` = mask30(c(9, 10))); rest()
    for (k in names(whole)) expect_match(img(k)$src, "^cache/", info = k)
    n_before <- length(list.files(home))
    nav("mini"); session$flushReact()
    for (k in names(whole)) expect_true(img(k)$wait, info = k)
    rest()
    for (k in names(whole)) { expect_match(img(k)$src, "^regional/", info = k); expect_false(img(k)$wait, info = k) }
    # a region that cannot be used (the drawn region emptied): the whole domain's pictures, nothing drawn; the region again, its frames of before
    folders_now <- list.files(home, recursive = TRUE)
    session$setInputs(`region-cells` = ""); rest()
    for (k in names(whole)) expect_match(img(k)$src, "^cache/", info = k)
    expect_equal(list.files(home, recursive = TRUE), folders_now)
    session$setInputs(`region-cells` = mask30(c(9, 10)))
    for (k in names(whole)) { expect_match(img(k)$src, "^regional/", info = k); expect_false(img(k)$wait, info = k) }
    # back to the whole domain while the images show their frames: the cache's pictures, as before
    forget(); session$setInputs(`region-region` = "domain")
    expect_equal(img("bands")$src, cache_url(p, "hist", "202401")); expect_equal(img("samples")$src, cache_url(p, "samples", "202401"))
    for (k in names(whole)) expect_false("wait" %in% names(img(k)), info = k)
    # the same region again: its frames of before, at once
    session$setInputs(`region-region` = "cells"); for (k in names(whole)) { expect_match(img(k)$src, "^regional/", info = k); expect_false(img(k)$wait, info = k) }
    session$setInputs(`region-region` = "domain")
    # and back to the whole domain while the images wait for a new region's frames: the cache's pictures with the mark taken off
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(14, 15))); for (k in names(whole)) expect_true(img(k)$wait, info = k)
    session$setInputs(`region-region` = "domain")
    for (k in names(whole)) { expect_match(img(k)$src, "^cache/", info = k); expect_false(img(k)$wait, info = k) }
    forget(); to("202402"); rest()
    for (k in names(whole)) expect_false("wait" %in% names(img(k)), info = k)
  })
  expect_false(dir.exists(home))   # the session ended: its folder, with every frame, is gone
  unlink(root, recursive = TRUE)
})

test_that("the Export dialog says that its figures show the whole domain while a region is chosen", {
  p <- square_product(); ns <- shiny::NS("mini-export")
  expect_null(export_region_note(NULL)); expect_null(export_region_note(region_resolve(region_domain(), p))); expect_null(export_region_note(region_resolve(region_mask("", 30), p)))
  note <- export_region_note(test_box(p))
  expect_equal(note, "These figures show the whole domain, not the box 82.9W to 82.5W, 26.25N to 26.5N. The region's numbers are a download of the Data Export page.")
  expect_match(export_region_note(region_resolve(region_mask(mask30(c(7, 8, 9)), 30), p)), "not the drawn region of 3 cells.", fixed = TRUE)
  html <- function(...) as.character(htmltools::renderTags(export_dialog(ns, p, "202402", ...))$html)
  with <- html(note = note); without <- html()
  expect_match(with, sprintf("<div class=\"export-hint export-region-note\">%s</div>", note), fixed = TRUE)
  expect_false(grepl("export-region-note", without, fixed = TRUE)); expect_identical(sub("<div class=\"export-hint export-region-note\">[^<]*</div>\\s*", "", with), without)
  # the dialog of the app: opened with the whole domain it is the dialog of before; with a region it carries the line
  src <- readLines(file.path(portal_root, "R", "mod_product.R"), warn = FALSE)
  expect_true(any(grepl("region = function() region$resolved())", src, fixed = TRUE)))
  expect_true(any(grepl(".export-region-note {", readLines(file.path(portal_root, "www", "portal.css"), warn = FALSE), fixed = TRUE)))
})

test_that("the browser marks a waiting panel and tells the server when the months play; the stylesheet dims the mark", {
  www <- function(f) { x <- readLines(file.path(portal_root, "www", f), warn = FALSE); x[!grepl("^\\s*//", x)] }
  has <- function(x, s) any(grepl(s, x, fixed = TRUE))
  panels <- www("panels.js")
  for (s in c("if (msg.wait !== undefined) {", "if (msg.wait) el.classList.add(\"panel-wait\");", "else if (!swapped && el.complete) el.classList.remove(\"panel-wait\");",
              "el.addEventListener(\"load\", clear); el.addEventListener(\"error\", clear);", "if (el._wait === mark) el.classList.remove(\"panel-wait\");")) expect_true(has(panels, s), info = s)
  expect_true(has(panels, "var swapped = msg.src !== undefined && el.getAttribute(\"src\") !== msg.src;")); expect_true(has(panels, "if (swapped) el.src = msg.src;"))
  keys <- www("keys.js")
  expect_true(has(keys, "if (playing !== told && window.Shiny && Shiny.setInputValue) { told = playing; Shiny.setInputValue(\"playing\", playing); }"))
  css <- readLines(file.path(portal_root, "www", "portal.css"), warn = FALSE)
  expect_true(has(css, ".panel-img.panel-wait { opacity: .35; }"))
  server <- readLines(file.path(portal_root, "R", "app_server.R"), warn = FALSE)
  expect_true(has(server, "playing <- shiny::reactive(isTRUE(input$playing))")); expect_true(has(server, "nav = nav, playing = playing)"))
  # the settling time is a setting of the preset, a quarter of a second unless the preset says otherwise
  expect_true(has(readLines(file.path(portal_root, "config", "redtide.R"), warn = FALSE), "settle_ms        = 250,"))
  module <- readLines(file.path(portal_root, "R", "mod_product.R"), warn = FALSE); code <- module[!grepl("^\\s*#", module)]
  expect_true(has(code, "if (is.null(site$settle_ms)) 250 else site$settle_ms"))
  # the settling is watched by one timer at a time: shiny::debounce() leaves a timer running for every change of a play (29 Nov 2026)
  expect_false(has(sub("#.*$", "", code), "debounce(")); expect_equal(sum(grepl("invalidateLater(settle_ms / 2)", code, fixed = TRUE)), 1L)
})
