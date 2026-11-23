test_that("the portal style file lays over the bundle facts and keeps the rest", {
  b <- read_bundle(fixture_dir)
  base <- style_from_bundle(b$style)
  over <- read_style_file(file.path(portal_root, "config", "style", "redtide.json"))
  st <- merge_style(base, over)
  expect_equal(st$units, "cells/L")                       # a bundle fact, kept
  expect_equal(st$bands$breaks, c(0, 1e3, 1e4, 1e5, 1e6, Inf))
  expect_equal(st$bands$colors[1], "#FDE725")             # from the portal file
  expect_equal(st$map$land, "wheat")
  expect_equal(st$labels$use$hybrid, "VIIRS + hulls nearshore")
  st2 <- merge_style(st, list(map = list(land = "khaki")))
  expect_equal(st2$map$land, "khaki"); expect_equal(st2$map$sea, "white")
})

test_that("palette_of expands the recipe to 402 colors and 403 finite breaks", {
  b <- read_bundle(fixture_dir)
  pal <- palette_of(b$style$palette)
  expect_equal(length(pal$colors), 402); expect_equal(length(pal$breaks_img), 403)
  expect_true(all(is.finite(pal$breaks_img)))
  expect_equal(pal$breaks[1:3], c(0, 9999, 10000)); expect_equal(pal$breaks[402], 4e6)
  expect_equal(toupper(pal$colors[1]), "#FFFFFF")
  expect_equal(pal$colors[402], "darkred")
})

test_that("the style hash is stable and changes with any key or the plot version", {
  b <- read_bundle(fixture_dir)
  st <- merge_style(style_from_bundle(b$style), read_style_file(file.path(portal_root, "config", "style", "redtide.json")))
  h1 <- style_hash(st); h2 <- style_hash(st)
  expect_equal(nchar(h1), 8); expect_equal(h1, h2)
  expect_false(style_hash(merge_style(st, list(map = list(land = "khaki")))) == h1)
  expect_false(style_hash(st, plot_version = "x") == h1)
  expect_false(style_hash(st, sizes = merge_style(st$sizes, list(main = list(w = 1201)))) == h1)
})

test_that("palette_of reads a stops palette: zero, the one band to 10k, the 10k steps, the top color", {
  pal <- palette_of(stops_palette("rainbow"))
  expect_equal(length(pal$colors), 402); expect_equal(length(pal$breaks_img), 403); expect_true(all(is.finite(pal$breaks_img)))
  expect_equal(pal$breaks[1:4], c(0, 1e-9, 1e4, 2e4)); expect_equal(pal$breaks[402], 4e6); expect_equal(pal$breaks[403], Inf)
  expect_equal(pal$colors[1], "#FFFFFF")     # exact zero
  expect_equal(pal$colors[2], "#E6F4FB")     # the band above zero to 10k: the color of the 10k stop
  expect_equal(pal$colors[402], "#8B0000")   # 4M and above
  bin <- function(v) findInterval(v, pal$breaks_img, left.open = TRUE)   # image()'s bins: breaks[k] < v <= breaks[k + 1]
  expect_equal(bin(c(155, 1e4, 10001, 4e6, 4000001)), c(2, 2, 3, 401, 402))
  expect_equal(pal$colors[bin(1e6)], stops_color(stops_palette("rainbow")$stops, 995000))   # a step takes the color of its midpoint
  expect_equal(stops_color(stops_palette("rainbow")$stops, c(1e6, 5e6)), c("#F4E01E", "#8B0000"))   # yellow at 1M; the top stop beyond the last
  red <- palette_of(stops_palette("red"))
  expect_equal(red$colors[c(1, 2, 402)], c("#FFFFFF", "#FDECEC", "#8B0000"))
  expect_error(palette_of(list(type = "viridis")), "not supported")
})

test_that("the stops expansion equals the colors the fetched bundle carries, in both palettes", {
  skip_if_not(file.exists(file.path(real_bundle, "style.json")), "no fetched bundle")
  st <- jsonlite::fromJSON(file.path(real_bundle, "style.json"), simplifyVector = TRUE)
  skip_if(is.null(st$palettes), "the fetched bundle is schema 1.0")
  for (nm in names(st$palettes)) {
    spec <- st$palettes[[nm]]
    expect_equal(length(spec$colors_hex), 402)
    bare <- spec; bare$colors_hex <- NULL
    expect_equal(palette_of(bare)$colors, spec$colors_hex)       # the portal's expansion is the pipeline's
    expect_equal(palette_of(spec)$colors, spec$colors_hex)       # and the bundle's colors are taken as given
  }
  expect_equal(st$palette$colors_hex, st$palettes[[st$palette$name]]$colors_hex)
})

test_that("each palette has its own style key and the other palettes stay out of it", {
  p <- mini_product_palettes()
  expect_equal(palette_names(p), c("rainbow", "red")); expect_equal(p$palette_default, "rainbow")
  keys <- vapply(p$variants, function(v) v$key, character(1))
  expect_equal(unname(keys[["rainbow"]]), p$key); expect_false(keys[["red"]] == keys[["rainbow"]])
  st <- p$style; st$palettes$red$stops$color[2] <- "#000000"
  expect_equal(style_hash(st), p$key)          # a change of the red palette leaves the rainbow's key
  st$palette_labels$red <- "Crimson"
  expect_equal(style_hash(st), p$key)          # and so does a change of the toggle's names
})
