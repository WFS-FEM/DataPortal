# The data root (R/product.R, data_root(); issue #10): data/, cache/ and the notes folders are read
# from the portal root unless the environment variable WFS_PORTAL_DATA names another folder that
# holds them in the same layout. With the variable not set every path is what it always was. With it
# set, or with a product built on another folder, the bundle, the notes and the cache are read and
# written there, while the code, the style file and ATTRIBUTION.md still come from the portal root.

# Run `code` with WFS_PORTAL_DATA set to `dir` (NULL: not set); the variable is unset afterwards.
with_data_root <- function(dir, code) {
  if (is.null(dir)) Sys.unsetenv("WFS_PORTAL_DATA") else Sys.setenv(WFS_PORTAL_DATA = dir)
  on.exit(Sys.unsetenv("WFS_PORTAL_DATA"))
  force(code)
}

# The fixture product with a notes folder that exists under the data root only (not in the repository).
notes_elsewhere_def <- function() product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                                              source = list(repo = "none/none", path = "none", branch = "main"),
                                              panels = c("map", "series", "bands", "samples", "thumbs", "info", "notes"),
                                              style_file = "config/style/redtide.json", info = "info_lines_redtide", notes = "notes_elsewhere/data")

# A folder that holds the notes fixture at notes_elsewhere/data: a data root for the fixture product.
data_folder <- function(name) {
  d <- normalizePath(tmp_folder(name), winslash = "/")
  dir.create(file.path(d, "notes_elsewhere", "data"), recursive = TRUE)
  src <- file.path(portal_root, "tests", "testthat", "fixtures", "mini_notes")
  file.copy(list.files(src, full.names = TRUE), file.path(d, "notes_elsewhere", "data"))
  d
}

test_that("the data root is the root given, unless WFS_PORTAL_DATA names a folder that exists", {
  with_data_root(NULL, {
    expect_equal(data_root(), "."); expect_equal(data_root("/some/root"), "/some/root")
    expect_equal(data_path("data", "redtide_5min"), file.path("data", "redtide_5min"))   # the app's paths, as they always were
    expect_equal(data_path("cache"), "cache")
    expect_equal(data_path("data", "x", root = "/some/root"), "/some/root/data/x")
  })
  with_data_root("", expect_equal(data_root("/some/root"), "/some/root"))                # set but empty: not set
  d <- normalizePath(tmp_folder("data_root_names"), winslash = "/")
  with_data_root(d, {
    expect_equal(data_root(), d); expect_equal(data_root("/some/root"), d)                # the variable wins over any root
    expect_equal(data_path("data", "redtide_5min"), file.path(d, "data", "redtide_5min"))
    expect_equal(data_path("cache"), file.path(d, "cache"))
  })
  with_data_root(file.path(d, "no_such_folder"),
                 expect_error(data_root(), "WFS_PORTAL_DATA names a folder that does not exist", fixed = TRUE))
  expect_equal(Sys.getenv("WFS_PORTAL_DATA", ""), "")                                    # nothing left set for the other tests
  unlink(d, recursive = TRUE)
})

test_that("with the variable not set a product is the product of before, its cache under the root given", {
  p <- mini_product()
  expect_false("data_root" %in% names(p))
  expect_equal(cache_dir(p), file.path(".", p$cache)); expect_equal(cache_dir(p, "/some/root"), file.path("/some/root", p$cache))
  expect_equal(cache_file(p, "main", "202402", "/some/root"), file.path("/some/root", "cache", "mini_toy", p$key, "main", "202402.png"))
  expect_error(make_product(notes_elsewhere_def(), read_bundle(fixture_dir), root = portal_root), "The notes folder of product mini is missing", fixed = TRUE)
})

test_that("a product built on another folder reads its notes there and keeps its cache there, whatever root is given", {
  skip_if_not_installed("png")
  d <- data_folder("data_root_product"); other <- normalizePath(tmp_folder("data_root_other"), winslash = "/")
  p <- make_product(notes_elsewhere_def(), read_bundle(fixture_dir), root = portal_root, data = d)
  expect_equal(p$data_root, d)
  expect_true("notes" %in% p$panels)
  expect_equal(p$notes$meta$notes_id, read_notes(file.path(portal_root, "tests", "testthat", "fixtures", "mini_notes"))$meta$notes_id)
  expect_equal(p$key, mini_product()$key)                                                 # the style file is still the portal root's
  expect_equal(p$cache, file.path("cache", "mini_toy", p$key))                            # the URL does not change with the folder
  expect_equal(cache_url(p, "main", "202402"), sprintf("cache/mini_toy/%s/main/202402.png", p$key))
  expect_equal(cache_dir(p), file.path(d, p$cache)); expect_equal(cache_dir(p, other), file.path(d, p$cache))
  expect_equal(series_file(p, "exposure", other), file.path(d, p$cache, "series_exposure.png"))
  # the pre-render, asked to work under another root, writes under the product's data root and nowhere else
  info <- prerender_product(p, root = other, quiet = TRUE)
  expect_equal(info$n_rendered, 2L)
  expect_true(all(file.exists(file.path(d, p$cache, c("manifest.csv", "cache_info.json", "map_geometry.json", "series_geometry.json", "main/202402.png", "thumb/none.png")))))
  expect_equal(length(list.files(other, recursive = TRUE)), 0L)
  expect_false(ensure_cache(p, other))                                                    # the fixed images are found where they were written
  files <- cache_month_files(p, "202401", root = other)
  expect_true(all(startsWith(unname(files), file.path(d, p$cache)))); expect_true(all(file.exists(files)))
  expect_equal(map_region(p, other), map_region(p, d))
  unlink(c(d, other), recursive = TRUE)
})

test_that("a palette variant of a product keeps the product's data root", {
  d <- data_folder("data_root_palettes")
  b <- read_bundle(fixture_dir)
  b$style$palette <- stops_palette("rainbow"); b$style$palettes <- list(rainbow = stops_palette("rainbow"), red = stops_palette("red"))
  p <- make_product(notes_elsewhere_def(), b, root = portal_root, data = d)
  r <- with_palette(p, "red")
  expect_equal(r$data_root, d)
  expect_equal(cache_dir(r, "/some/root"), file.path(d, "cache", "mini_toy", r$key)); expect_false(identical(r$key, p$key))
  unlink(d, recursive = TRUE)
})

test_that("with WFS_PORTAL_DATA set a product is built on that folder by default; set to the portal root itself it changes nothing", {
  d <- data_folder("data_root_env")
  with_data_root(d, {
    p <- make_product(notes_elsewhere_def(), read_bundle(fixture_dir), root = portal_root)
    expect_equal(p$data_root, d); expect_equal(cache_dir(p, portal_root), file.path(d, p$cache))
  })
  with_data_root(portal_root, {
    def <- notes_elsewhere_def(); def$notes <- "tests/testthat/fixtures/mini_notes"
    p <- make_product(def, read_bundle(fixture_dir), root = portal_root)
    expect_false("data_root" %in% names(p)); expect_true("notes" %in% p$panels)
  })
  unlink(d, recursive = TRUE)
})

test_that("the pre-render script, run with WFS_PORTAL_DATA set, reads the bundle and the notes there and writes the cache there", {
  testthat::skip_if_not(dir.exists(real_bundle), "data/redtide_5min is not fetched")
  env <- new.env(); sys.source(file.path(portal_root, "config", "products.R"), envir = env); def <- env$products$redtide
  d <- normalizePath(tmp_folder("data_root_script"), winslash = "/")
  dir.create(file.path(d, "data")); file.copy(real_bundle, file.path(d, "data"), recursive = TRUE)
  rscript <- file.path(R.home("bin"), "Rscript"); script <- file.path(portal_root, "scripts", "prerender.R")
  stamp <- function() file.info(list.files(file.path(portal_root, "cache", def$bundle), pattern = "^cache_info[.]json$", recursive = TRUE, full.names = TRUE))$mtime
  before <- stamp()
  with_data_root(d, {
    # the notes folder is not there yet: the script stops for it, naming the folder under the data root
    out <- suppressWarnings(system2(rscript, c(shQuote(script), "redtide", "--months", "202401"), stdout = TRUE, stderr = TRUE))
    expect_false(is.null(attr(out, "status")))
    expect_true(any(grepl(file.path(d, def$notes), out, fixed = TRUE)))
    dir.create(file.path(d, dirname(def$notes)), recursive = TRUE); file.copy(file.path(portal_root, def$notes), file.path(d, dirname(def$notes)), recursive = TRUE)
    out <- system2(rscript, c(shQuote(script), "redtide", "--months", "202401"), stdout = TRUE, stderr = TRUE)
    expect_null(attr(out, "status"))
  })
  made <- list.files(file.path(d, "cache", def$bundle), recursive = TRUE)
  expect_true(length(made) > 0)
  expect_true(any(grepl("/main/202401[.]png$", made))); expect_true(any(grepl("/cache_info[.]json$", made)))
  expect_true(any(grepl(file.path(d, "cache", def$bundle), out, fixed = TRUE)))           # the script's report names the folder it wrote
  expect_equal(stamp(), before)                                                           # the repository's own cache was not touched
  unlink(d, recursive = TRUE)
})
