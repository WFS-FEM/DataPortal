# The deployable folder (scripts/build_deploy.R; issue #10): what a host needs to run the app and
# nothing else, built here from the repository's own bundle and cache without the pre-render and
# without the manifest (which asks the package repositories; the deploy workflow writes it). The
# folder is read back: its entries, what it must not hold, the bundle against its own manifest, the
# cache of the current keys, the preset written into it, DEPLOY.json, and the app's objects built
# from it in a fresh R process. A test skips when the bundle is not fetched or the cache is not
# pre-rendered.

build_script <- file.path(portal_root, "scripts", "build_deploy.R")
run_build <- function(...) {
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(shQuote(build_script), ...), stdout = TRUE, stderr = TRUE))
  list(lines = out, status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"))
}
all_files <- function(dir) sort(list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE))
skip_without_cache <- function() {
  p <- real_product()
  for (nm in palette_names(p)) {
    pv <- with_palette(p, nm)
    testthat::skip_if_not(all(file.exists(unlist(lapply(cache_kinds(pv), function(k) cache_file(pv, k, pv$viewer_months, portal_root))))), "the cache is not pre-rendered")
  }
  p
}

test_that("the build refuses a folder inside the repository, a folder that is not empty and a preset that is not one", {
  r <- run_build(shQuote(file.path(portal_root, "docs", "site_here")), "--no-prerender", "--no-manifest")
  expect_false(r$status == 0L); expect_true(any(grepl("built outside the repository", r$lines, fixed = TRUE)))
  expect_false(dir.exists(file.path(portal_root, "docs", "site_here")))
  d <- normalizePath(tmp_folder("deploy_not_empty"), winslash = "/"); writeLines("x", file.path(d, "kept.txt"))
  r <- run_build(shQuote(d), "--no-prerender", "--no-manifest")
  expect_false(r$status == 0L); expect_true(any(grepl("The folder is not empty", r$lines, fixed = TRUE)))
  expect_equal(all_files(d), "kept.txt")                                                 # nothing was written beside it
  d2 <- file.path(d, "sub")
  for (bad in c("config/no_such_preset.R", "config/products.R", "config/local.example.R", "R/product.R")) {
    r <- run_build(shQuote(d2), "--preset", bad, "--no-prerender", "--no-manifest")
    expect_false(r$status == 0L); expect_true(any(grepl("--preset names a preset file of config/", r$lines, fixed = TRUE)))
  }
  r <- run_build(shQuote(d2), "--no-such-option")
  expect_false(r$status == 0L); expect_true(any(grepl("Not understood: --no-such-option", r$lines, fixed = TRUE)))
  expect_false(dir.exists(d2))
  unlink(d, recursive = TRUE)
})

test_that("the built folder holds what the app reads and nothing else, and the app's objects build from it", {
  p <- skip_without_cache()
  out <- file.path(normalizePath(tmp_folder("deploy_build"), winslash = "/"), "site")
  r <- run_build(shQuote(out), "--no-prerender", "--no-manifest")
  expect_equal(r$status, 0L)
  files <- all_files(out)
  expect_true(any(grepl(sprintf("total +%d files", length(files)), r$lines)))             # the script's own count is the folder's
  # the entries, and what a deploy must not carry
  expect_equal(sort(unique(sub("/.*$", "", files))), sort(c("ATTRIBUTION.md", "DEPLOY.json", "DESCRIPTION", "LICENSE", "R", "app.R", "cache", "config", "data", "datasets", "www")))
  parts <- strsplit(files, "/", fixed = TRUE)
  expect_false(any(vapply(parts, function(x) any(x %in% c("raw", "checks", "docs", "tests", "hoard", "scripts", ".github")), logical(1))))
  expect_false(any(grepl("[.](html|Rproj)$", files))); expect_false("config/local.R" %in% files); expect_false("manifest.json" %in% files)
  # the code as it is in the repository
  code <- c("app.R", "DESCRIPTION", "ATTRIBUTION.md", "LICENSE", file.path("R", list.files(file.path(portal_root, "R"), pattern = "[.]R$")),
            file.path("www", grep("[.]html$", list.files(file.path(portal_root, "www")), value = TRUE, invert = TRUE)), "config/products.R", "config/portal.R", "config/redtide.R", "config/style/redtide.json")
  expect_true(all(code %in% files))
  expect_equal(unname(tools::md5sum(file.path(out, code))), unname(tools::md5sum(file.path(portal_root, code))))
  expect_equal(sum(grepl("^R/", files)), length(list.files(file.path(portal_root, "R"), pattern = "[.]R$")))
  # the preset travels in the folder
  active <- readLines(file.path(out, "config", "active.R"))
  expect_equal(active[length(active)], "source(\"config/portal.R\", local = TRUE)")
  # the bundle, every file of it (the one whose name begins with a dot too), and it verifies against its own manifest
  expect_equal(all_files(file.path(out, "data", "redtide_5min")), all_files(real_bundle))
  expect_true(".gitattributes" %in% all_files(file.path(out, "data", "redtide_5min")))
  b <- read_bundle(file.path(out, "data", "redtide_5min"))
  expect_equal(b$id, "redtide_5min")
  expect_equal(sort(list.files(file.path(out, "data"))), "redtide_5min")
  # the notes folder, and of the dataset nothing else
  expect_equal(all_files(file.path(out, "datasets", "redtide_reports", "data")), all_files(file.path(portal_root, "datasets", "redtide_reports", "data")))
  expect_equal(list.files(file.path(out, "datasets", "redtide_reports")), "data")
  # the cache: the folders of the product's current keys, whole, and no other
  keys <- vapply(p$variants, function(v) v$key, character(1))
  expect_equal(sort(list.files(file.path(out, "cache", "redtide_5min"))), sort(unname(keys)))
  for (k in keys) expect_equal(all_files(file.path(out, "cache", "redtide_5min", k)), all_files(file.path(portal_root, "cache", "redtide_5min", k)))
  # what was built
  d <- jsonlite::fromJSON(file.path(out, "DEPLOY.json"), simplifyVector = FALSE)
  expect_equal(d$preset, "config/portal.R"); expect_equal(d$title, "WFS-FEM Data Portal"); expect_equal(unlist(d$products), "redtide")
  expect_equal(d$bundles[[1]]$bundle, "redtide_5min"); expect_equal(d$bundles[[1]]$commit, p$source$fetched_commit)
  expect_equal(unlist(d$bundles[[1]]$months), c(p$viewer_months[1], p$viewer_months[length(p$viewer_months)]))
  expect_equal(vapply(d$cache, function(x) x$key, character(1)), unname(keys)); expect_equal(unique(vapply(d$cache, function(x) x$viewer_months, integer(1))), length(p$viewer_months))
  expect_true(is.null(d$commit) || grepl("^[0-9a-f]{40}$", d$commit))
  expect_match(d$built_at, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")
  # a fresh R process in the folder, as a host starts the app: the preset of the folder, the product, and nothing left to render
  s <- tempfile(fileext = ".R")
  writeLines(c("for (f in sort(list.files('R', pattern = '[.]R$', full.names = TRUE))) source(f)",
               "source('config/active.R', local = TRUE); source('config/products.R', local = TRUE)",
               "p <- make_product(products[[site$products[1]]], read_bundle(data_path('data', products[[site$products[1]]]$bundle)), root = '.')",
               "rendered <- vapply(palette_names(p), function(nm) ensure_cache(with_palette(p, nm), '.'), logical(1))",
               "cat(site$title, '|', p$id, '|', length(p$viewer_months), '|', any(rendered), '|', is.null(p$notes), '|', file.exists(cache_file(p, 'main', p$viewer_months[1])), '\\n')"), s)
  owd <- setwd(out)
  res <- system2(file.path(R.home("bin"), "Rscript"), shQuote(s), stdout = TRUE, stderr = FALSE)
  setwd(owd)
  expect_equal(trimws(res[length(res)]), sprintf("WFS-FEM Data Portal | redtide | %d | FALSE | FALSE | TRUE", length(p$viewer_months)))
  expect_equal(all_files(out), files)                                                    # starting from the folder wrote nothing into it
  unlink(c(dirname(out), s), recursive = TRUE)
})
