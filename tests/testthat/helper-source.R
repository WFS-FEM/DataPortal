# Source the application code for the tests (the app itself auto-sources R/ through shiny).
Sys.unsetenv("WFS_PORTAL_DATA")   # the tests read the repository's own data, cache and fixtures; the tests of the data root set the variable themselves
portal_root <- normalizePath(testthat::test_path("..", ".."), winslash = "/")
for (f in sort(list.files(file.path(portal_root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
fixture_dir <- file.path(portal_root, "tests", "testthat", "fixtures", "mini_bundle")
real_bundle <- file.path(portal_root, "data", "redtide_5min")

# A fresh, empty folder under the session's temporary folder.
tmp_folder <- function(name) { d <- file.path(tempdir(), name); unlink(d, recursive = TRUE); dir.create(d); d }

# The real product (the red tide maps of data/redtide_5min), built once for the tests that use it;
# a test that calls it skips when the bundle is not fetched.
.real <- new.env()
real_product <- function() {
  testthat::skip_if_not(dir.exists(real_bundle), "data/redtide_5min is not fetched")
  if (is.null(.real$product)) {
    env <- new.env(); sys.source(file.path(portal_root, "config", "products.R"), envir = env)
    .real$product <- make_product(env$products$redtide, read_bundle(real_bundle, verify = FALSE), root = portal_root)
  }
  .real$product
}

# The fixture product: the mini bundle as the red tide product definition (every panel).
mini_product <- function() {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = c("map", "series", "bands", "samples", "thumbs", "info"),
                     style_file = "config/style/redtide.json", info = "info_lines_redtide")
  make_product(def, read_bundle(fixture_dir), root = portal_root)
}

# The fixture product on a grid of square cells of 1/8 degree (the fixture's own are 1/6 by 1/10
# degree, which an ESRI ASCII grid cannot hold): the same cells, values and samples, moved to the
# extent -83 to -82.25 and 26 to 26.625, where every edge and every center is exact in binary.
square_product <- function() {
  p <- mini_product()
  p$samples$lon <- -83 + (p$samples$lon + 83) * 0.75; p$samples$lat <- 26 + (p$samples$lat - 26) * 1.25
  p$grid$extent <- c(-83, -82.25, 26, 26.625); p$grid$xllcorner <- -83; p$grid$yllcorner <- 26; p$grid$cellsize <- 0.125
  p$cells$lon <- -83 + (p$cells$col - 0.5) / 8; p$cells$lat <- 26.625 - (p$cells$row - 0.5) / 8
  p
}

# The stops palettes of bundle schema 1.1 (the rainbow and the red of RedTideMaps issue #26), as style.json carries them
# without colors_hex, so palette_of() expands them here.
stops_palette <- function(name) {
  stops <- list(rainbow = list(value = c(0, 1e4, 2.5e5, 1e6, 2e6, 3e6, 4e6), color = c("#FFFFFF", "#E6F4FB", "#7BD389", "#F4E01E", "#F5961E", "#D7261E", "#8B0000")),
                red = list(value = c(0, 1e4, 1e6, 4e6), color = c("#FFFFFF", "#FDECEC", "#E8443C", "#8B0000")))[[name]]
  list(type = "stops", name = name, stops = stops, breaks = list(zero = 0, eps = 1e-9, first_band_top = 10000, step = 10000, last = 4000000), above = "#8B0000")
}

# The fixture product on a schema 1.1 style: the palette is the rainbow, the palettes the rainbow and the red.
mini_product_palettes <- function(panels = c("map", "series", "bands", "dist", "samples", "thumbs", "info")) {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = panels, style_file = "config/style/redtide.json", info = "info_lines_redtide")
  b <- read_bundle(fixture_dir)
  b$style$palette <- stops_palette("rainbow")
  b$style$palettes <- list(rainbow = stops_palette("rainbow"), red = stops_palette("red"))
  make_product(def, b, root = portal_root)
}
