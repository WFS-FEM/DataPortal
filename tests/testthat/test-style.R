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
  expect_false(style_hash(st, plot_version = "2") == h1)
  expect_false(style_hash(st, sizes = merge_style(st$sizes, list(main = list(w = 1201)))) == h1)
})
