# The pre-render cache on the fixture product: the four panels of every viewer month and none for the
# placeholders, the placeholder thumbnail, the series per metric with its geometry, the manifest; a
# second run renders nothing; a changed value re-renders its year; a missing panel renders lazily.
cache_product <- function() {
  def <- product_def(id = "mini", name = "Mini", bundle = "mini_toy", layer = "mini",
                     source = list(repo = "none/none", path = "none", branch = "main"),
                     panels = c("map", "series", "bands", "samples", "thumbs", "info"),
                     style_file = "config/style/redtide.json", info = "info_lines_redtide")
  make_product(def, read_bundle(fixture_dir), root = portal_root)
}

test_that("the cache paths carry the bundle id and the style key", {
  p <- cache_product()
  expect_equal(p$cache, file.path("cache", "mini_toy", p$key))
  expect_equal(cache_url(p, "main", "202402"), sprintf("cache/mini_toy/%s/main/202402.png", p$key))
  expect_equal(series_url(p, "exposure"), sprintf("cache/mini_toy/%s/series_exposure.png", p$key))
  expect_equal(cache_kinds(p), c("main", "thumb", "hist", "samples"))
  p2 <- p; p2$panels <- c("map", "info")
  expect_equal(cache_kinds(p2), "main")
  p3 <- p; p3$panels <- c(p3$panels, "dist")
  expect_equal(cache_kinds(p3), c("main", "thumb", "hist", "dist", "samples"))
  expect_equal(unname(cache_rel("series", "exposure")), "series_exposure.png")
})

test_that("the value histogram renders as a cache kind when the product shows it", {
  skip_if_not_installed("png")
  p <- cache_product(); p$panels <- c(p$panels, "dist")
  root <- file.path(tempdir(), "cache_dist_test"); unlink(root, recursive = TRUE)
  files <- render_month(p, "202402", "dist", root)
  expect_equal(unname(files[["dist"]]), cache_file(p, "dist", "202402", root))
  expect_true(file.exists(files[["dist"]]))
  expect_equal(dim(png::readPNG(files[["dist"]]))[2:1], c(p$style$sizes$dist$w, p$style$sizes$dist$h))
  unlink(root, recursive = TRUE)
})

test_that("year_digests is stable and changes with a value, a summary cell or a sample", {
  p <- cache_product()
  d <- year_digests(p)
  expect_equal(names(d), "2024"); expect_equal(nchar(d[[1]]), 32)
  expect_equal(year_digests(p), d)
  q <- p; q$values[which(!is.na(q$values[, "202402"]))[1], "202402"] <- 42
  expect_false(year_digests(q)[[1]] == d[[1]])
  q <- p; q$summary$exposure[2] <- q$summary$exposure[2] + 1
  expect_false(year_digests(q)[[1]] == d[[1]])
  q <- p; q$samples$cells[1] <- q$samples$cells[1] + 1
  expect_false(year_digests(q)[[1]] == d[[1]])
  q <- p; q$samples <- NULL
  expect_false(year_digests(q)[[1]] == d[[1]])
})

test_that("prerender writes the panels of the viewer months, the placeholder, the series and the manifest", {
  skip_if_not_installed("png")
  p <- cache_product()
  root <- file.path(tempdir(), "cache_root_1"); unlink(root, recursive = TRUE)
  info <- prerender_product(p, root = root, quiet = TRUE)
  dir <- cache_dir(p, root)
  expect_true(dir.exists(dir))
  for (k in c("main", "thumb", "hist", "samples")) {
    expect_true(all(file.exists(cache_file(p, k, c("202401", "202402"), root))))
    expect_false(any(file.exists(cache_file(p, k, sprintf("2024%02d", 3:12), root))))
    sz <- p$style$sizes[[k]]
    expect_equal(dim(png::readPNG(cache_file(p, k, "202402", root)))[2:1], c(sz$w, sz$h))
  }
  expect_true(file.exists(cache_file(p, "thumb", "none", root)))
  for (metric in names(p$style$series$metrics)) expect_true(file.exists(series_file(p, metric, root)))
  geom <- read_series_geometry(p, root)
  expect_equal(names(geom), names(p$style$series$metrics))
  expect_equal(geom$exposure$n, 2); expect_equal(geom$exposure$first, "202401"); expect_equal(geom$exposure$last, "202402")
  expect_true(geom$exposure$x0 > 0 && geom$exposure$x0 < geom$exposure$x1 && geom$exposure$x1 < 1)
  man <- read_cache_manifest(p, root)
  expect_equal(nrow(man), 4 * 2 + 1 + length(p$style$series$metrics))
  expect_true(all(file.exists(file.path(dir, man$file))))
  expect_equal(man$bytes, unname(file.info(file.path(dir, man$file))$size))
  expect_true(all(man$digest[man$yrmo != "none" & man$kind != "series"] == year_digests(p)[["2024"]]))
  expect_true(all(man$digest[man$yrmo == "none" | man$kind == "series"] == ""))
  expect_equal(info$n_rendered, 2); expect_equal(info$n_skipped, 0); expect_equal(info$files, nrow(man))
  expect_true(file.exists(file.path(dir, "cache_info.json")))
  info2 <- jsonlite::fromJSON(file.path(dir, "cache_info.json"))
  expect_equal(info2$key, p$key); expect_equal(info2$plot_version, PLOT_VERSION); expect_equal(info2$n_rendered, 2)
  # a second run renders nothing; a forced run renders everything again
  t_main <- file.info(cache_file(p, "main", "202402", root))$mtime
  info3 <- prerender_product(p, root = root, quiet = TRUE)
  expect_equal(info3$n_rendered, 0); expect_equal(info3$n_skipped, 2)
  expect_equal(file.info(cache_file(p, "main", "202402", root))$mtime, t_main)
  expect_equal(nrow(read_cache_manifest(p, root)), nrow(man))
  info4 <- prerender_product(p, root = root, force = TRUE, quiet = TRUE)
  expect_equal(info4$n_rendered, 2)
  unlink(root, recursive = TRUE)
})

test_that("a changed value re-renders its year; a missing panel renders lazily; ensure_cache fills an empty folder", {
  p <- cache_product()
  root <- file.path(tempdir(), "cache_root_2"); unlink(root, recursive = TRUE)
  prerender_product(p, root = root, quiet = TRUE)
  q <- p; q$values[which(!is.na(q$values[, "202401"]))[1], "202401"] <- 777
  info <- prerender_product(q, root = root, quiet = TRUE)
  expect_equal(info$n_rendered, 2)   # the whole year, not the month
  man <- read_cache_manifest(q, root)
  expect_true(all(man$digest[man$kind == "main"] == year_digests(q)[["2024"]]))
  # lazy render of a missing panel
  f <- cache_file(q, "hist", "202402", root)
  unlink(f)
  expect_false(file.exists(f))
  files <- cache_month_files(q, "202402", root = root)
  expect_true(file.exists(f)); expect_equal(unname(files[["hist"]]), f)
  # a placeholder month renders nothing
  files <- cache_month_files(q, "202405", root = root)
  expect_false(any(file.exists(files)))
  # ensure_cache: nothing to do on a complete cache; on an empty one the fixed images and the manifest only
  expect_false(ensure_cache(q, root = root))
  unlink(cache_dir(q, root), recursive = TRUE)
  expect_true(ensure_cache(q, root = root))
  expect_true(file.exists(cache_file(q, "thumb", "none", root))); expect_true(file.exists(series_file(q, "exposure", root)))
  expect_false(file.exists(cache_file(q, "main", "202402", root)))
  expect_equal(nrow(read_cache_manifest(q, root)), 1 + length(q$style$series$metrics))
  expect_true(file.exists(cache_month_files(q, "202402", root = root)[["main"]]))   # the lazy path fills a month
  prerender_product(q, root = root, quiet = TRUE)
  # a subset run keeps the other rows of the manifest
  info <- prerender_product(q, root = root, months = "202402", force = TRUE, quiet = TRUE)
  expect_equal(info$n_rendered, 1)
  expect_equal(nrow(read_cache_manifest(q, root)), nrow(man))
  # prune removes the folders of other keys
  other <- file.path(dirname(cache_dir(q, root)), "deadbeef"); dir.create(other, recursive = TRUE)
  prerender_product(q, root = root, prune = TRUE, quiet = TRUE)
  expect_false(dir.exists(other)); expect_true(dir.exists(cache_dir(q, root)))
  unlink(root, recursive = TRUE)
})
