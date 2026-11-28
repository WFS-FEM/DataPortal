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
  expect_true(file.exists(file.path(dir, "map_geometry.json")))   # the map region for the hover
  region <- map_region(p, root)
  expect_equal(names(region), c("plt", "usr", "w", "h", "info")); expect_equal(c(region$w, region$h), c(p$style$sizes$main$w, p$style$sizes$main$h))   # info: the count box (issue #19; test-region-view.R)
  expect_true(all(region$plt > 0 & region$plt < 1) && region$plt[1] < region$plt[2] && region$plt[3] < region$plt[4])
  expect_true(region$usr[1] <= p$geometry$xlim[1] && region$usr[2] >= p$geometry$xlim[2])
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

# The pixel arithmetic of the hover (www/hover.js, R/geometry.R cell_at) against the main panel as
# rendered: pixel <- (plt, usr) <- longitude and latitude; the color under a cell center is the color
# of its value.
pixel_of <- function(region, lon, lat) {
  list(x = (region$plt[1] + (lon - region$usr[1]) / (region$usr[2] - region$usr[1]) * (region$plt[2] - region$plt[1])) * region$w,
       y = (1 - (region$plt[3] + (lat - region$usr[3]) / (region$usr[4] - region$usr[3]) * (region$plt[4] - region$plt[3]))) * region$h)
}
lonlat_of <- function(region, x, y) {
  list(lon = region$usr[1] + (x / region$w - region$plt[1]) / (region$plt[2] - region$plt[1]) * (region$usr[2] - region$usr[1]),
       lat = region$usr[3] + ((1 - y / region$h) - region$plt[3]) / (region$plt[4] - region$plt[3]) * (region$usr[4] - region$usr[3]))
}
color_at <- function(img, px) unname(img[round(px$y), round(px$x), 1:3])
# the color of a value as image() picks it: right-closed intervals, (breaks[i], breaks[i + 1]]
palette_color <- function(p, v) unname(grDevices::col2rgb(p$palette$colors[findInterval(v, p$palette$breaks_img, left.open = TRUE)])[, 1] / 255)

test_that("the map region puts every cell of the rendered main panel under its own pixel (the hover)", {
  skip_if_not_installed("png")
  p <- cache_product()
  root <- file.path(tempdir(), "cache_region"); unlink(root, recursive = TRUE)
  region <- map_region(p, root)   # measured and written when the cache has none
  expect_true(file.exists(file.path(cache_dir(p, root), "map_geometry.json")))
  expect_equal(map_region(p, root), region)
  img <- png::readPNG(cache_month_files(p, "202402", "main", root)[["main"]])
  v <- p$values[, "202402"]
  for (i in which(!is.na(v) & v > 0)) expect_equal(color_at(img, pixel_of(region, p$cells$lon[i], p$cells$lat[i])), palette_color(p, v[i]), tolerance = 0.02)
  land <- which(!p$cells$water)[1]
  expect_equal(color_at(img, pixel_of(region, p$cells$lon[land], p$cells$lat[land])), unname(grDevices::col2rgb(p$style$map$land)[, 1] / 255), tolerance = 0.02)
  # the pointer arithmetic lands on the cell: every center's pixel maps back to its own cell
  px <- pixel_of(region, p$cells$lon, p$cells$lat); ll <- lonlat_of(region, px$x, px$y)
  expect_equal(cell_at(ll$lon, ll$lat, p$grid), p$cells$cell)
  expect_true(is.na(cell_at(lonlat_of(region, 2, 2)$lon, lonlat_of(region, 2, 2)$lat, p$grid)))   # the top-left corner of the image is off the map
  unlink(root, recursive = TRUE)
})

test_that("the map region of the real product matches its cached main panel of 2018-09", {
  skip_if_not_installed("png")
  skip_if_not(dir.exists(real_bundle), "data/redtide_5min is not fetched")
  source(file.path(portal_root, "config", "products.R"), local = TRUE)
  p <- make_product(products$redtide, read_bundle(real_bundle, verify = FALSE), root = portal_root)
  f <- cache_file(p, "main", "201809", portal_root)
  skip_if_not(file.exists(f), "the main panel of 2018-09 is not pre-rendered")
  region <- measure_map_region(p)   # measured, not written: the tests leave the real cache alone
  img <- png::readPNG(f)
  v <- p$values[, "201809"]
  set.seed(18)
  for (i in sample(which(!is.na(v) & v > 1e4), 40)) expect_equal(color_at(img, pixel_of(region, p$cells$lon[i], p$cells$lat[i])), palette_color(p, v[i]), tolerance = 0.02)
  box <- which(p$cells$water & !p$cells$domain)[1]   # the Atlantic-side box: no data, gray
  expect_equal(color_at(img, pixel_of(region, p$cells$lon[box], p$cells$lat[box])), unname(grDevices::col2rgb(p$style$map$nodata)[, 1] / 255), tolerance = 0.02)
})

test_that("a non-default palette caches only the panels drawn in the map palette, in its own folder", {
  skip_if_not_installed("png")
  p <- mini_product_palettes(); r <- with_palette(p, "red")
  expect_equal(cache_kinds(p), c("main", "thumb", "hist", "dist", "samples"))
  expect_equal(cache_kinds(r), c("main", "thumb", "dist"))
  root <- file.path(tempdir(), "cache_palettes"); unlink(root, recursive = TRUE)
  i1 <- prerender_product(p, root = root, quiet = TRUE)
  i2 <- prerender_product(r, root = root, prune = TRUE, quiet = TRUE)      # pruning keeps the other palette's folder
  expect_true(dir.exists(cache_dir(p, root))); expect_true(dir.exists(cache_dir(r, root)))
  expect_equal(i2$kinds, c("main", "thumb", "dist")); expect_length(i2$metrics, 0)
  expect_true(all(file.exists(cache_file(r, c("main", "thumb", "dist"), "202402", root))))
  expect_false(dir.exists(file.path(cache_dir(r, root), "hist"))); expect_false(file.exists(series_file(r, "exposure", root)))
  expect_false(ensure_cache(r, root)); expect_false(ensure_cache(p, root))   # both complete
  # a stale folder of another key goes with --prune, the two palettes stay
  dir.create(file.path(root, "cache", "mini_toy", "deadbeef"), recursive = TRUE)
  prerender_product(p, root = root, prune = TRUE, quiet = TRUE)
  expect_false(dir.exists(file.path(root, "cache", "mini_toy", "deadbeef"))); expect_true(dir.exists(cache_dir(r, root)))
  # the cells of the map carry each palette's own colors
  region <- map_region(p, root)
  v <- p$values[, "202402"]
  for (q in list(p, r)) {
    img <- png::readPNG(cache_file(q, "main", "202402", root))
    for (i in which(!is.na(v) & v > 0)) expect_equal(color_at(img, pixel_of(region, q$cells$lon[i], q$cells$lat[i])), palette_color(q, v[i]), tolerance = 0.02)
  }
})
