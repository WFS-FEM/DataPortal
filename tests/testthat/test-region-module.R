# The region of the app (issue #19; R/mod_region.R): its block in the sidebar (the three choices,
# the fields of a box, the tools of a drawn region, the field that holds its cells, the opening
# states), the region its inputs describe, the message that draws it over a map, the line that
# states it, and the module on shiny::testServer (the region as given and as resolved, a refusal
# with its reason, three regions in a burst leaving the last). The controls and the messages are
# those issue #3 built into the Data Export page; what was tested there is tested here.
skip_if_not_installed("shiny")

mask30 <- function(cells) paste(as.integer(1:30 %in% cells), collapse = "")
with_hook <- function(hook, code) {   # WFS_PORTAL_OPEN set for one call
  old <- Sys.getenv("WFS_PORTAL_OPEN", unset = NA); Sys.setenv(WFS_PORTAL_OPEN = hook)
  on.exit(if (is.na(old)) Sys.unsetenv("WFS_PORTAL_OPEN") else Sys.setenv(WFS_PORTAL_OPEN = old))
  code
}

test_that("the Region block offers the three choices on one row, the fields of a box and the tools of a drawn region, under its own input names", {
  p <- square_product()
  html <- as.character(mod_region_ui("mini-region", p))
  expect_match(html, "class=\"region-block\"", fixed = TRUE)
  expect_match(html, "<label class=\"control-label\" id=\"mini-region-region-label\" for=\"mini-region-region\">Region</label>", fixed = TRUE)   # labeled as the sidebar's other controls
  # the three choices, the whole domain ticked, each with its longer wording as its tooltip, on one row
  expect_match(html, "<input[^>]*name=\"mini-region-region\"[^>]*value=\"domain\"[^>]*checked")
  for (v in c("box", "cells")) { expect_match(html, sprintf("<input[^>]*name=\"mini-region-region\"[^>]*value=\"%s\"", v)); expect_false(grepl(sprintf("name=\"mini-region-region\"[^>]*value=\"%s\"[^>]*checked", v), html)) }
  expect_match(html, "<span title=\"The whole domain: every grid cell with data\">Whole domain</span>", fixed = TRUE)
  expect_match(html, "<span title=\"A bounding box: typed, or drawn on the map\">Box</span>", fixed = TRUE)
  expect_match(html, "<span title=\"A drawn region: outlined or shaded on the map\">Drawn region</span>", fixed = TRUE)
  expect_match(html, "class=\"radio-inline\"", fixed = TRUE); expect_match(html, "<div class=\"region-seg\">", fixed = TRUE)   # radio buttons, which the stylesheet shows as one row of buttons
  # a box: four fields that open on the grid's edges and commit on leaving them; how to draw it; its rules, in the words of the Data Export page of #3, in a line that unfolds
  for (k in c("west", "east", "south", "north")) expect_match(html, sprintf("id=\"mini-region-%s\"", k), fixed = TRUE)
  expect_match(html, "id=\"mini-region-west\"[^>]*value=\"-83\"|value=\"-83\"[^>]*id=\"mini-region-west\""); expect_match(html, "data-update-on=\"blur\"", fixed = TRUE)
  expect_match(html, "Type the edges, or draw the box: drag across the map.", fixed = TRUE)
  expect_match(html, "<details class=\"region-rules\">\\s*<summary>How a box is read</summary>")
  expect_match(html, "Decimal degrees; west of Greenwich is negative. The grid runs from -83 to -82.25 and from 26 to 26.625. A cell is in the box when its center is; a sample by its own position.", fixed = TRUE)
  expect_match(html, "Or draw it: drag across the map, and the box takes the whole grid cells under the drag.", fixed = TRUE)
  # a drawn region: the lasso and the brush with their settings, Undo and Clear, and the field that holds the region's cells, empty until a stroke
  expect_match(html, "<input[^>]*name=\"mini-region-tool\"[^>]*value=\"lasso\"[^>]*checked"); expect_match(html, "<input[^>]*name=\"mini-region-tool\"[^>]*value=\"brush\"")
  expect_match(html, "<input[^>]*name=\"mini-region-stroke\"[^>]*value=\"add\"[^>]*checked"); expect_match(html, "<input[^>]*name=\"mini-region-stroke\"[^>]*value=\"erase\"")
  expect_match(html, "<input[^>]*name=\"mini-region-brush\"[^>]*value=\"3\"[^>]*checked")
  for (name in c("<span title=\"Lasso: outline an area\">Lasso</span>", "<span title=\"Brush: shade cells\">Brush</span>", "<span title=\"Add to the region\">Add</span>",
                 "<span title=\"Erase from it\">Erase</span>", ">1 cell wide</span>", ">3 cells</span>", ">5 cells</span>")) expect_match(html, name, fixed = TRUE)
  for (b in c("region-undo", "region-clear")) expect_match(html, sprintf("class=\"btn btn-outline-secondary btn-sm %s\" data-prefix=\"mini-region-\"", b), fixed = TRUE)
  expect_match(html, "id=\"mini-region-cells\"[^>]*value=\"\""); expect_match(html, "class=\"region-cells-field\"", fixed = TRUE)
  expect_match(html, "Outline or shade the region on the map, stroke by stroke.", fixed = TRUE)
  expect_match(html, "<summary>How a drawn region is read</summary>", fixed = TRUE)
  expect_match(html, "Draw on the map: the lasso takes the grid cells inside its outline, the brush the cells it passes over. Each stroke adds to the region, or takes from it with Erase. A cell is in the region when it is outlined or shaded; a sample when its cell is, so shading a land cell on the coast includes the samples taken there.", fixed = TRUE)
  # the panels of a box and of a drawn region are shown by the block's own choice, and the line that states the region is an output of the block
  expect_match(html, "data-display-if=\"input.region == &#39;box&#39;\" data-ns-prefix=\"mini-region-\"|data-display-if=\"input.region == 'box'\" data-ns-prefix=\"mini-region-\"")
  expect_match(html, "data-display-if=\"input.region == &#39;cells&#39;\" data-ns-prefix=\"mini-region-\"|data-display-if=\"input.region == 'cells'\" data-ns-prefix=\"mini-region-\"")
  expect_match(html, "id=\"mini-region-status\"", fixed = TRUE)
})

test_that("the block opens on the region of WFS_PORTAL_OPEN, on the Data page or on the Dashboard", {
  p <- square_product()
  shaded <- with_hook("data:cells:-82.9,-82.5,26.25,26.5", list(html = as.character(mod_region_ui("mini-region", p)), state = data_page_state()))
  expect_equal(shaded$state, list(open = TRUE, region = "cells", box = NULL, cells_box = c(-82.9, -82.5, 26.25, 26.5)))
  expect_match(shaded$html, "<input[^>]*name=\"mini-region-region\"[^>]*value=\"cells\"[^>]*checked")
  expect_match(shaded$html, sprintf("id=\"mini-region-cells\"[^>]*value=\"%s\"", mask30(c(8, 9, 10, 14, 15, 16))))   # the drawn region of the cells whose centers lie in that box
  boxed <- with_hook("data:box:-82.9,-82.5,26.25,26.5", list(html = as.character(mod_region_ui("mini-region", p)), state = data_page_state()))
  expect_equal(boxed$state, list(open = TRUE, region = "box", box = c(-82.9, -82.5, 26.25, 26.5), cells_box = NULL))
  expect_match(boxed$html, "<input[^>]*name=\"mini-region-region\"[^>]*value=\"box\"[^>]*checked"); expect_match(boxed$html, "value=\"-82.9\"", fixed = TRUE)
  # the same regions with the app left on the Dashboard: region:box:..., region:cells, region:cells:...
  expect_equal(data_page_state("region:box:-82.9,-82.5,26.25,26.5"), list(open = FALSE, region = "box", box = c(-82.9, -82.5, 26.25, 26.5), cells_box = NULL))
  expect_equal(data_page_state("region:cells:-82.9,-82.5,26.25,26.5"), list(open = FALSE, region = "cells", box = NULL, cells_box = c(-82.9, -82.5, 26.25, 26.5)))
  expect_equal(data_page_state("region:cells"), list(open = FALSE, region = "cells", box = NULL, cells_box = NULL))
  expect_equal(data_page_state("region"), list(open = FALSE, region = "domain", box = NULL, cells_box = NULL))
  expect_equal(data_page_state("region:box:1,2,3"), list(open = FALSE, region = "domain", box = NULL, cells_box = NULL))   # not four numbers: the whole domain
  expect_equal(data_page_state("export:box:-82.9,-82.5,26.25,26.5")$region, "domain")                                     # another head sets no region
  on_dash <- with_hook("region:box:-82.9,-82.5,26.25,26.5", as.character(mod_region_ui("mini-region", p)))
  expect_match(on_dash, "<input[^>]*name=\"mini-region-region\"[^>]*value=\"box\"[^>]*checked"); expect_match(on_dash, "value=\"-82.5\"", fixed = TRUE)
  site <- list(title = "T", layout = "auto", speeds_ms = c(500, 200, 100), play_interval_ms = 200)
  page <- with_hook("region:box:-82.9,-82.5,26.25,26.5", htmltools::renderTags(app_ui(site, list(mini = p)))$html)
  expect_match(page, "class=\"tab-pane active\" data-value=\"mini\"", fixed = TRUE)   # the Dashboard is the page shown
})

test_that("the inputs describe a region, and nothing is judged yet", {
  expect_equal(region_of_inputs(list(), 30)$type, "domain"); expect_equal(region_of_inputs(list(region = "domain", west = -82.9, cells = mask30(8)), 30)$type, "domain")   # the fields are not read for the whole domain
  b <- region_of_inputs(list(region = "box", west = -82.9, east = -82.5, south = 26.25, north = 26.5), 30)
  expect_equal(b, region_box(-82.9, -82.5, 26.25, 26.5))
  expect_true(is.na(region_of_inputs(list(region = "box", west = NA, east = -82.5, south = 26.25, north = 26.5), 30)$west))   # an empty field: a box all the same, refused when it is resolved
  f <- region_of_inputs(list(region = "cells", cells = mask30(c(7, 8, 9))), 30)
  expect_equal(f$type, "cells"); expect_equal(f$cells, c(7, 8, 9)); expect_equal(f$hash, region_cells(c(7, 8, 9))$hash)
  expect_length(region_of_inputs(list(region = "cells"), 30)$cells, 0)                                 # the field has not reported
  expect_match(region_of_inputs(list(region = "cells", cells = "011"), 30)$problem, "not a list of this grid's 30 cells")
})

test_that("the message of the overlay is the one the Data Export page sent for the same inputs", {
  p <- square_product(); pr <- list(plt = c(0.1, 0.9, 0.1, 0.9), usr = c(-83, -82.25, 26, 26.625))
  cases <- list(list(region = "domain"), list(), list(region = "box", west = -82.9, east = -82.5, south = 26.25, north = 26.5),
                list(region = "box", west = -83, east = -82.9, south = 26, north = 26.625),          # a box on land
                list(region = "box", west = NA, east = -82.9, south = 26, north = 26.625),           # a missing edge
                list(region = "cells", cells = mask30(c(7, 8, 9))), list(region = "cells", cells = mask30(c(1, 7))),   # a drawn region; land alone
                list(region = "cells", cells = ""), list(region = "cells", cells = "011"))
  for (input in cases) {
    given <- region_of_inputs(input, 30)
    expect_identical(region_overlay_message(p, given, region_resolve(given, p), pr, "o"), region_message(p, input, pr, "o"), info = paste(unlist(input), collapse = " "))
  }
  m <- region_overlay_message(p, region_box(-82.9, -82.5, 26.25, 26.5), region_resolve(region_box(-82.9, -82.5, 26.25, 26.5), p), pr, "o")
  expect_equal(m$id, "o"); expect_equal(m$type, "box"); expect_true(m$ok); expect_equal(as.numeric(m$box), c(-82.9, -82.5, 26.25, 26.5))
  expect_equal(which(strsplit(m$mask, "")[[1]] == "1"), c(8L, 9L, 10L, 14L, 15L, 16L)); expect_equal(c(m$ncols, m$nrows), c(6, 5)); expect_equal(as.numeric(m$plt), pr$plt)
  d <- region_overlay_message(p, region_domain(), NULL, pr, "o")   # the whole domain: nothing to draw, and nothing resolved for it
  expect_equal(d$type, "domain"); expect_null(d$mask); expect_null(d$box); expect_null(d$ok)
  fm <- region_overlay_message(p, region_cells(c(7, 8, 9)), region_resolve(region_cells(c(7, 8, 9)), p), pr, "o")
  expect_equal(fm$type, "cells"); expect_true(fm$ok); expect_equal(fm$listed, mask30(c(7, 8, 9))); expect_equal(fm$mask, mask30(c(8, 9))); expect_null(fm$box)
})

test_that("one line states the region: its cells with data and their area, its notes, or why it cannot be used", {
  p <- square_product(); line <- function(region) as.character(region_status_tag(region_resolve(region, p)))
  km2 <- function(cells) fmt_n(round(sum(p$cells$km2[cells])))
  expect_null(region_status_tag(region_resolve(region_domain(), p)))   # nothing for the whole domain: the choice itself names it
  expect_match(line(region_box(-82.9, -82.5, 26.25, 26.5)), sprintf("<div class=\"region-status-line\">6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N, %s km2</div>", km2(c(8, 9, 10, 14, 15, 16))), fixed = TRUE)
  expect_match(line(region_box(-83, -82.25, 26, 26.625)), sprintf("20 grid cells in the box 83W to 82.25W, 26N to 26.625N, %s km2", km2(which(p$cells$domain))), fixed = TRUE)   # a box over the whole grid is a box
  expect_match(line(region_box(-82.85, -82.8, 26.4, 26.45)), sprintf("1 grid cell in the box 82.85W to 82.8W, 26.4N to 26.45N, %s km2", km2(8)), fixed = TRUE)   # one cell
  expect_match(line(region_box(-82.95, -82.9, 26.4, 26.45)), "region-refused-line\">The box holds no grid cell with data: its cell lies on land or on water without data<", fixed = TRUE)   # a box on one land cell
  cut <- line(region_box(-84, -82.5, 26.25, 26.5))   # a box that reaches beyond the grid: its note under the line
  expect_match(cut, "<div class=\"data-note\">The box reaches beyond the grid (longitude -83 to -82.25, latitude 26 to 26.625) and ends at its edge.</div>", fixed = TRUE)
  free <- line(region_cells(c(7, 8, 9)))
  expect_match(free, "2 grid cells in the drawn region of 3 cells", fixed = TRUE)
  expect_match(free, "<div class=\"data-note\">1 of its cells lies on land or on water without data: no map value there; the samples taken in it are included.</div>", fixed = TRUE)
  no <- line(region_box(NA, -82.5, 26.25, 26.5))
  expect_match(no, "<div class=\"region-status-line region-refused-line\">The box needs four numbers, west, east, south and north: west missing or not a number</div>", fixed = TRUE)
  expect_match(line(region_cells(integer(0))), "region-refused-line\">The drawn region holds no cell yet: outline or shade it on the map<", fixed = TRUE)
  expect_match(line(region_cells(c(1, 7))), "region-refused-line\">The drawn region holds no grid cell with data: its 2 cells lie on land or on water without data<", fixed = TRUE)
})

test_that("the module gives the region as given and as resolved, states it, and keeps the last of a burst", {
  p <- square_product()
  shiny::testServer(mod_region_server, args = list(id = "mini-region", product = p), {
    given <- session$returned$given; resolved <- session$returned$resolved
    status <- function() { s <- tryCatch(output$status, error = function(e) NULL); if (is.null(s)) "" else paste(as.character(s$html), collapse = "") }   # the line's HTML; empty when the block shows none
    expect_equal(session$returned$prefix, "mini-region-")           # the prefix a map's wrapper carries
    expect_equal(given()$type, "domain"); expect_true(resolved()$ok); expect_equal(resolved()$n_cells, 20)   # before the block reports: the whole domain
    expect_equal(status(), "")                                       # and no line for it
    session$setInputs(region = "domain", west = -83, east = -82.25, south = 26, north = 26.625, cells = "", tool = "lasso", brush = "3", stroke = "add")   # the block as it opens
    expect_equal(given()$type, "domain"); expect_equal(resolved()$n_cells, 20); expect_equal(status(), "")
    session$setInputs(region = "box")                                # the choice alone: the box of the grid's own edges
    expect_equal(given(), region_box(-83, -82.25, 26, 26.625)); expect_true(resolved()$ok); expect_equal(resolved()$n_cells, 20)
    expect_match(output$status$html, "20 grid cells in the box 83W to 82.25W, 26N to 26.625N", fixed = TRUE)
    session$setInputs(west = -82.9, east = -82.5, south = 26.25, north = 26.5)
    expect_equal(resolved()$cells, c(8L, 9L, 10L, 14L, 15L, 16L)); expect_equal(resolved()$region, region_box(-82.9, -82.5, 26.25, 26.5))
    expect_match(output$status$html, "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N", fixed = TRUE); expect_false(grepl("refused", output$status$html))
    session$setInputs(west = NA)                                     # a field emptied: refused, with the reason in the line
    expect_false(resolved()$ok); expect_match(output$status$html, "region-refused-line", fixed = TRUE)
    expect_match(output$status$html, "The box needs four numbers, west, east, south and north: west missing or not a number", fixed = TRUE)
    session$setInputs(west = -82.9, region = "cells")                # a drawn region with no cell yet
    expect_equal(given()$type, "cells"); expect_false(resolved()$ok)
    expect_match(output$status$html, "The drawn region holds no cell yet: outline or shade it on the map", fixed = TRUE)
    session$setInputs(cells = mask30(c(7, 8, 9)))                    # a stroke: the field's text is the region
    expect_equal(resolved()$inside, c(7L, 8L, 9L)); expect_equal(resolved()$cells, c(8L, 9L)); expect_equal(region_tag(given()), region_tag(region_cells(c(7, 8, 9))))
    expect_match(output$status$html, "2 grid cells in the drawn region of 3 cells", fixed = TRUE)
    expect_match(output$status$html, "1 of its cells lies on land or on water without data", fixed = TRUE)
    before <- given()
    session$setInputs(tool = "brush", brush = "5", stroke = "erase") # the tools' settings are not the region
    expect_identical(given(), before)
    session$setInputs(cells = "011")                                 # text that is not this grid's list
    expect_match(output$status$html, "The drawn region is not a list of this grid(&#39;|')s 30 cells: draw it again")
    # three regions one after the other, as quick clicks send them: what stays is the last
    session$setInputs(cells = mask30(c(8, 9))); session$setInputs(region = "domain"); session$setInputs(region = "box", west = -82.75)
    expect_equal(given(), region_box(-82.75, -82.5, 26.25, 26.5)); expect_equal(resolved()$cells, c(9L, 10L, 15L, 16L))
    expect_match(output$status$html, "4 grid cells in the box 82.75W to 82.5W, 26.25N to 26.5N", fixed = TRUE)
    session$setInputs(region = "domain")
    expect_equal(given()$type, "domain"); expect_equal(status(), "")
  })
})

test_that("the region chosen in the sidebar is the region of the Data page's download and of its overlay", {
  skip_if_not_installed("png"); skip_if_not_installed("zip")
  p <- square_product()
  root <- file.path(tempdir(), "cache_region_module"); unlink(root, recursive = TRUE); dir.create(root)
  file.copy(file.path(portal_root, "ATTRIBUTION.md"), root)
  prerender_product(p, root = root, quiet = TRUE)
  month <- list(yrmo = shiny::reactiveVal("202402"), index = shiny::reactiveVal(2))
  shiny::testServer(mod_product_server, args = list(id = "mini", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = root), {
    session$flushReact()
    over <- function() session$userData$panel_msgs[["mini-data-overlay"]]
    kind <- function() { m <- over(); m[names(m) == "type"][[2]] }   # the region's type: the first `type` of a recorded message is the message's own
    session$setInputs(`data-items` = "monthly", `data-from_month` = "01", `data-from_year` = "2024", `data-to_month` = "02", `data-to_year` = "2024")
    expect_match(output[["data-summary"]]$html, "20 grid cells in the whole domain", fixed = TRUE); expect_equal(kind(), "domain")
    session$setInputs(`region-region` = "box", `region-west` = -82.9, `region-east` = -82.5, `region-south` = 26.25, `region-north` = 26.5)
    expect_match(output[["data-summary"]]$html, "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N", fixed = TRUE)
    expect_match(output[["region-status"]]$html, "6 grid cells in the box 82.9W to 82.5W, 26.25N to 26.5N", fixed = TRUE)
    expect_equal(kind(), "box"); expect_true(over()$ok); expect_equal(which(strsplit(over()$mask, "")[[1]] == "1"), c(8L, 9L, 10L, 14L, 15L, 16L))
    z <- output[["data-download"]]
    expect_equal(basename(z), "mini_data_202401-202402_box_82.9W-82.5W_26.25N-26.5N.zip")
    direct <- file.path(root, "direct.zip"); export_run_data(p, export_spec_data(p, "202401", "202402", region = region_box(-82.9, -82.5, 26.25, 26.5), items = "monthly"), direct, root = root)
    key <- function(f) { l <- zip::zip_list(f); l <- l[order(l$filename), ]; paste(l$filename, l$uncompressed_size, l$crc32) }
    expect_identical(key(z), key(direct))                            # the files the command line writes for the same box
    session$setInputs(`region-region` = "cells", `region-cells` = mask30(c(7, 8, 9)))
    expect_match(output[["data-summary"]]$html, "2 grid cells in the drawn region of 3 cells", fixed = TRUE)
    expect_equal(basename(output[["data-download"]]), sprintf("mini_data_202401-202402_%s.zip", region_tag(region_cells(c(7, 8, 9)))))
    expect_equal(kind(), "cells"); expect_equal(over()$listed, mask30(c(7, 8, 9)))
    session$setInputs(`region-cells` = "")                           # the region cleared: no download, and the reason on the page and in the sidebar
    expect_equal(output[["data-ok"]], "no"); expect_match(output[["data-summary"]]$html, "The drawn region holds no cell yet", fixed = TRUE)
    expect_match(output[["region-status"]]$html, "The drawn region holds no cell yet", fixed = TRUE)
    session$setInputs(`region-region` = "domain")
    expect_equal(output[["data-ok"]], "yes"); expect_equal(kind(), "domain")
  })
  unlink(root, recursive = TRUE)
})

test_that("the region keeps its state in the browser: the module never updates an input", {
  for (f in c("mod_region.R", "mod_data.R")) {
    src <- readLines(file.path(portal_root, "R", f)); code <- src[!grepl("^\\s*#", src)]
    expect_false(any(grepl("update[A-Za-z]*Input|updateSelectize|updateCheckbox|updateNumeric|updateText|nav_select|updateTabsetPanel", code)), info = f)
  }
  page <- as.character(mod_data_ui("mini-data", square_product(), netcdf = TRUE, region_prefix = "mini-region-"))
  for (k in c("region", "west", "east", "south", "north", "cells", "tool", "brush", "stroke")) expect_false(grepl(sprintf("mini-data-%s\"", k), page, fixed = TRUE), info = k)   # the Data page has no region input of its own
})
