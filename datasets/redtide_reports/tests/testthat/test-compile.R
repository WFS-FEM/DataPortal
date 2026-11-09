# The compilation rule on synthetic reports (SCHEMA.md, "The compilation rule").
mk <- function(id, date, source = "fwc_web", mx = "low", bloom = "not_stated", fk = "not_stated", fkc = "", ri = "not_stated", ric = "",
               key = paste("Key of", id), regions = "sw", regions_none = "", detected = "", bloomc = "", quality = "full", ps = NA, pe = NA) {
  data.frame(report_id = id, source = source, publisher = if (source == "noaa_habofs") "NOAA NOS" else "FWC-FWRI", report_date = date, regions = regions, regions_none = regions_none,
             period_start = ps, period_end = pe, max_category = mx, bloom_statement = bloom, counties_detected = detected, counties_bloom = bloomc,
             fish_kills = fk, fish_kill_counties = fkc, respiratory = ri, respiratory_counties = ric, key_sentence = key, parse_quality = quality, stringsAsFactors = FALSE)
}

test_that("a month takes the maximum category, its report's headline, and unions of counties", {
  r <- rbind(mk("fwc_20180907", "2018-09-07", mx = "medium", detected = "Sarasota", bloomc = "Sarasota", fk = "yes", fkc = "Sarasota"),
             mk("fwc_20180914", "2018-09-14", mx = "high", detected = "Sarasota;Lee", bloomc = "Lee", ri = "yes", ric = "Lee", key = "A bloom persists."),
             mk("fwc_20180921", "2018-09-21", mx = "medium", detected = "Lee"))
  m <- compile_months(r, last_yrmo = "201809")
  x <- m[m$yrmo == "201809", ]
  expect_equal(x$coverage_tier, "A")
  expect_equal(x$n_reports, 3L)
  expect_equal(x$max_category, "high")
  expect_equal(x$max_category_report_id, "fwc_20180914")
  expect_equal(x$headline_quote, "A bloom persists.")
  expect_equal(x$bloom_reported, "yes")
  expect_equal(x$counties_detected, "Sarasota;Lee")
  expect_equal(x$counties_bloom, "Sarasota;Lee")
  expect_equal(x$fish_kills_any, "yes"); expect_equal(x$fish_kill_counties, "Sarasota")
  expect_equal(x$respiratory_any, "yes"); expect_equal(x$respiratory_counties, "Lee")
  expect_equal(x$report_dates, "2018-09-07;2018-09-14;2018-09-21")
})

test_that("ties go to the latest report; yes/no/not_stated follow the rule", {
  r <- rbind(mk("fwc_20200103", "2020-01-03", mx = "low", key = "First."), mk("fwc_20200110", "2020-01-10", mx = "low", key = "Second.", fk = "no"))
  x <- compile_months(r, last_yrmo = "202001"); x <- x[x$yrmo == "202001", ]
  expect_equal(x$headline_report_id, "fwc_20200110")
  expect_equal(x$fish_kills_any, "no")
  expect_equal(x$respiratory_any, "not_stated")
  expect_equal(x$bloom_reported, "no")
})

test_that("tiers and notes: pre-2001, a gap, NOAA only, one FWC report", {
  r <- rbind(mk("fwc_20160408", "2016-04-08", mx = "high"), mk("noaa_20160405_sw", "2016-04-05", source = "noaa_habofs", key = "NOAA says."),
             mk("noaa_20160505_sw", "2016-05-05", source = "noaa_habofs", key = "NOAA May."))
  m <- compile_months(r, last_yrmo = "201606")
  expect_equal(m$coverage_tier[m$yrmo == "199009"], "pre2001")
  expect_match(m$note[m$yrmo == "199009"], "^No FWC status report existed before 2001")
  expect_equal(m$coverage_tier[m$yrmo == "201604"], "B")
  expect_equal(m$noaa_condition_quote[m$yrmo == "201604"], "NOAA says.")
  expect_equal(m$coverage_tier[m$yrmo == "201605"], "C")
  expect_true(is.na(m$max_category[m$yrmo == "201605"]))
  expect_equal(m$coverage_tier[m$yrmo == "201606"], "D")
  expect_match(m$note[m$yrmo == "201606"], "^No FWC status report was retrieved")
  expect_equal(nrow(m), length(all_yrmo("201606")))
})

test_that("the region rollup uses county clauses and the regions reported empty", {
  r <- rbind(mk("fwc_20211229", "2021-12-29", mx = "very_low", regions = "ec;nw;sw", regions_none = "nw;ec", detected = "Charlotte"))
  cty <- data.frame(report_id = "fwc_20211229", region = "sw", county = "Charlotte", cat_min = "very_low", cat_max = "very_low", n_samples = NA, qualifier = "offshore", verbatim = "x", stringsAsFactors = FALSE)
  m <- compile_months(r, last_yrmo = "202112")
  mr <- compile_month_regions(r, cty, m)
  expect_equal(mr$max_category[mr$region == "sw"], "very_low")
  expect_equal(mr$max_category[mr$region == "nw"], "not_detected")
  expect_equal(mr$max_category[mr$region == "ec"], "not_detected")
  expect_equal(mr$counties_detected[mr$region == "sw"], "Charlotte")
})

test_that("dedupe keeps one report per date with the richest copy preferred", {
  p <- data.frame(source = c("fwc_web", "fwc_govdelivery", "fwc_web"), copy_key = c("a", "b", "c"), section = c(1, 1, 1), text_path = "x", url = "u", archive_url = NA, archive_timestamp = c("20160413", NA, "20160420"),
                  sha256_text = "s", n_chars = 1, copy_flags = "", report_date = c("2016-04-08", "2016-04-08", "2016-04-08"), regions = "sw",
                  county_categories = c("Pinellas:background-high:18", "Pinellas:background-high:18;Lee:background-low:22", NA),
                  fish_kills = c("yes", "yes", "not_stated"), respiratory = c("yes", "yes", "not_stated"), bloom_statement = "yes", max_category = c("high", "high", NA),
                  key_sentence = "A bloom persists.", stringsAsFactors = FALSE)
  d <- dedupe_reports(p)
  expect_equal(nrow(d$reports), 1)
  expect_equal(d$reports$copy_key, "b")
  expect_equal(d$reports$n_copies, 3L)
  expect_true(d$reports$copies_disagree)
  expect_equal(d$copies$report_id, rep("fwc_20160408", 3))
  expect_equal(d$copies$copy_id[d$copies$preferred == "yes"], "b#1")
  expect_equal(sum(d$copies$agrees_with_preferred == "no"), 1)
})
