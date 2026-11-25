# The package check of the app's start (R/packages.R): what it loads and what it only looks up.

test_that("the package check lists what is absent among the optional packages and those it only looks up", {
  chk <- suppressMessages(check_packages(pkgs = "stats", optional = "no.such.package.a", asked = c("no.such.package.b", "utils")))
  expect_equal(chk$required, "stats")
  expect_equal(chk$optional_absent, c("no.such.package.a", "no.such.package.b"))
  expect_message(check_packages(pkgs = "stats", optional = character(0), asked = "no.such.package.b"), "Optional package(s) not installed: no.such.package.b", fixed = TRUE)
  expect_error(check_packages(pkgs = "no.such.package.c"), "Missing package(s): no.such.package.c", fixed = TRUE)
  expect_equal(formals(check_packages)$asked, "ncdf4")
})

test_that("the package check refuses a required package older than the version the portal needs, the one DESCRIPTION states", {
  have <- as.character(utils::packageVersion("stats"))
  expect_error(check_packages(pkgs = "stats", optional = character(0), asked = character(0), minimum = c(stats = "99.0.0")),
               sprintf("stats %s is installed and 99.0.0 or later is needed\nInstall with: install.packages(c(\"stats\"))", have), fixed = TRUE)
  expect_silent(check_packages(pkgs = "stats", optional = character(0), asked = character(0), minimum = c(stats = have)))       # the version itself is enough
  expect_silent(check_packages(pkgs = "stats", optional = character(0), asked = character(0), minimum = c(utils = "99.0.0")))   # only the required packages are judged
  expect_equal(eval(formals(check_packages)$minimum), c(shiny = "1.11.0"))
  expect_match(paste(readLines(file.path(portal_root, "DESCRIPTION")), collapse = "\n"), "shiny (>= 1.11.0)", fixed = TRUE)
  expect_true(utils::compareVersion(as.character(utils::packageVersion("shiny")), "1.11.0") >= 0)   # this library runs the page: numericInput(updateOn = "blur")
  expect_true("updateOn" %in% names(formals(shiny::numericInput)))
})

test_that("the package check of a fresh session finds ncdf4 without loading it", {
  skip_if_not_installed("ncdf4")
  s <- tempfile(fileext = ".R")
  writeLines(c(sprintf("source(%s)", deparse(file.path(portal_root, "R", "packages.R"))),
               "chk <- suppressMessages(check_packages())",
               "cat('ncdf4' %in% chk$optional_absent, 'ncdf4' %in% loadedNamespaces(), 'zip' %in% loadedNamespaces(), '\\n')"), s)
  out <- system2(file.path(R.home("bin"), "Rscript"), shQuote(s), stdout = TRUE, stderr = FALSE)
  expect_equal(trimws(out[length(out)]), "FALSE FALSE TRUE")         # installed, not loaded; a required package is loaded
  unlink(s)
})

test_that("a data download loads ncdf4 for the NetCDF file and for nothing else", {
  skip_if_not_installed("ncdf4"); skip_if_not_installed("zip")
  s <- tempfile(fileext = ".R"); d <- tmp_folder("packages_ncdf4")
  writeLines(c(sprintf("root <- %s; out <- %s", deparse(portal_root), deparse(normalizePath(d, winslash = "/"))),
               "for (f in sort(list.files(file.path(root, 'R'), pattern = '[.]R$', full.names = TRUE))) source(f)",
               "def <- product_def(id = 'mini', name = 'Mini', bundle = 'mini_toy', layer = 'mini', source = list(repo = 'none/none', path = 'none', branch = 'main'),",
               "                   panels = c('map', 'series', 'bands', 'samples', 'thumbs', 'info'), style_file = 'config/style/redtide.json', info = 'info_lines_redtide')",
               "p <- make_product(def, read_bundle(file.path(root, 'tests', 'testthat', 'fixtures', 'mini_bundle')), root = root)",
               "p$grid$extent <- c(-83, -82.25, 26, 26.625); p$cells$lon <- -83 + (p$cells$col - 0.5) / 8; p$cells$lat <- 26.625 - (p$cells$row - 0.5) / 8   # square cells, as square_product()",
               "p$samples$lon <- -83 + (p$samples$lon + 83) * 0.75; p$samples$lat <- 26 + (p$samples$lat - 26) * 1.25",
               "a <- export_spec_data(p, '202401', '202402', items = c('monthly', 'values', 'samples', 'ascii'))   # the request asks whether ncdf4 is installed",
               "export_run_data(p, a, file.path(out, 'a.zip'), root = root)",
               "before <- 'ncdf4' %in% loadedNamespaces()",
               "b <- export_spec_data(p, '202402', items = 'netcdf')",
               "asked <- 'ncdf4' %in% loadedNamespaces()",
               "export_run_data(p, b, file.path(out, 'b.zip'), root = root)",
               "cat(a$ok, before, b$ok, asked, 'ncdf4' %in% loadedNamespaces(), '\\n')"), s)
  out <- system2(file.path(R.home("bin"), "Rscript"), shQuote(s), stdout = TRUE, stderr = FALSE)
  expect_equal(trimws(out[length(out)]), "TRUE FALSE TRUE FALSE TRUE")   # not loaded by the tables and the ASCII grids, nor by the request for the NetCDF file; loaded by its writing
  expect_setequal(list.files(d), c("a.zip", "b.zip"))
  unlink(s); unlink(d, recursive = TRUE)
})
