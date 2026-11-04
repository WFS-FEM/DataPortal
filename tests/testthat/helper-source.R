# Source the application code for the tests (the app itself auto-sources R/ through shiny).
portal_root <- normalizePath(testthat::test_path("..", ".."), winslash = "/")
for (f in sort(list.files(file.path(portal_root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
fixture_dir <- file.path(portal_root, "tests", "testthat", "fixtures", "mini_bundle")
real_bundle <- file.path(portal_root, "data", "redtide_5min")
