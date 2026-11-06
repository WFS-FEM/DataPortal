# The parsers against the fixture copies and the expected table written by scripts/make_fixtures.R
# after a review by eye. A change that alters any of these fields must be reviewed and the table
# regenerated with --write-expected.
exp <- read_csv_chr(fixture("expected_reports.csv"))
fields <- c("report_date", "era", "regions", "max_category", "bloom_statement", "counties_detected", "counties_bloom",
            "fish_kills", "fish_kill_counties", "respiratory", "respiratory_counties", "key_sentence", "county_categories", "parse_quality")

for (fx in unique(exp$fixture)) {
  test_that(paste("fixture", fx, "parses as reviewed"), {
    r <- parse_copy(fixture("raw", paste0(fx, ".json")))
    e <- exp[exp$fixture == fx, ]
    if (all(e$section == "0")) { expect_equal(nrow(r$reports), 0); return(invisible()) }
    expect_equal(nrow(r$reports), nrow(e))
    for (i in seq_len(nrow(e))) for (f in fields) {
      got <- r$reports[[f]][i]; want <- e[[f]][i]
      got <- if (is.na(got)) NA_character_ else as.character(got); want <- if (is.na(want)) NA_character_ else want
      expect_identical(got, want, info = paste(fx, "section", i, "field", f))
    }
  })
}

test_that("a page with a midweek update and a Friday report gives two reports in page order", {
  r <- parse_copy(fixture("raw", "fwc_web/2011/20110810_wb20110810205940.json"))
  expect_equal(r$reports$report_date, c("2011-08-09", "2011-08-05"))
  expect_equal(r$reports$era, c("midweek", "regional"))
  expect_true(all(r$counties$copy_key == r$reports$copy_key[1]))
})

test_that("every parser returns the same report columns", {
  a <- parse_copy(fixture("raw", "noaa_habofs/2018/HAB20180517_2018041_SFL.json"))$reports
  b <- parse_copy(fixture("raw", "fwc_govdelivery/2017/20170120_gd181cb1c.json"))$reports
  d <- parse_copy(fixture("raw", "fwc_web/2016/20160413_wb20160413021127.json"))$reports
  expect_identical(names(a), names(b)); expect_identical(names(b), names(d))
})
