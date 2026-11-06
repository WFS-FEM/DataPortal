# Source the application code for the tests (the app itself auto-sources R/ through shiny).
portal_root <- normalizePath(testthat::test_path("..", ".."), winslash = "/")
for (f in sort(list.files(file.path(portal_root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
fixture_dir <- file.path(portal_root, "tests", "testthat", "fixtures", "mini_bundle")
real_bundle <- file.path(portal_root, "data", "redtide_5min")

# The fixture product: the mini bundle as the red tide product definition (every panel).
mini_product <- function() {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = c("map", "series", "bands", "samples", "thumbs", "info"),
                     style_file = "config/style/redtide.json", info = "info_lines_redtide")
  make_product(def, read_bundle(fixture_dir), root = portal_root)
}
