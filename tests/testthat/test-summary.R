test_that("band_counts is right-closed on the positive values", {
  v <- c(NA, 0, 500, 1e3, 1e4, 10001, 1e5, 1e6, 2e6)
  expect_equal(band_counts(v), c(7, 2, 1, 2, 1, 1))   # 1,000 in <= 1k; 10,000 in 1k to 10k
  expect_equal(band_counts(numeric(0)), c(0, 0, 0, 0, 0, 0))
})

test_that("exposure_of sums the domain only", {
  expect_equal(exposure_of(c(1, 2, NA, 4), c(TRUE, TRUE, FALSE, FALSE)), 3)
})

test_that("the count box puts the exposure first, then the positives and the classes in k and M", {
  b <- read_bundle(fixture_dir)
  style <- merge_style(style_from_bundle(b$style), read_style_file(file.path(portal_root, "config", "style", "redtide.json")))
  s <- utils::read.csv(file.path(fixture_dir, "summary", "mini.csv"), colClasses = c(yrmo = "character"))
  l <- map_info_lines(s[2, ], style)
  expect_equal(l[1], "exposure 5,560,000 cells/L")
  expect_equal(l[2], "5 positives")
  expect_equal(l[3:7], c("1 <= 1k", "1 1k to 10k", "1 10k to 100k", "1 100k to 1M", "1 > 1M"))
  sl <- sample_info_lines(s[2, ], style)
  expect_equal(sl[1:2], c("6 samples", "4 positives"))
})

test_that("the number formats", {
  expect_equal(fmt_n(1234567), "1,234,567")
  expect_equal(fmt_big(c(950, 12345, 310492554, 1.2e9)), c("950", "12.3k", "310.5M", "1.2B"))
  expect_equal(fmt_big(1000), "1k")
})

test_that("the month titles", {
  expect_equal(month_name("201809"), "September 2018")
  expect_equal(month_short(c("201809", "202601")), c("Sep 2018", "Jan 2026"))
})
