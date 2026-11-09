test_that("dates are read in the forms the reports use", {
  expect_equal(parse_date_any("August 4, 2006"), as.Date("2006-08-04"))
  expect_equal(parse_date_any("Aug. 4, 2006"), as.Date("2006-08-04"))
  expect_equal(parse_date_any("4 January 2010"), as.Date("2010-01-04"))
  expect_equal(parse_date_any("Red Tide Report 1.20.17"), as.Date("2017-01-20"))
  expect_equal(parse_date_any("01/20/2017 03:52 PM EST"), as.Date("2017-01-20"))
  expect_equal(parse_date_any("2021-12-29"), as.Date("2021-12-29"))
  expect_true(is.na(parse_date_any("no date here")))
})

test_that("counts come from number words, pairs and digits", {
  expect_equal(parse_count("nine"), 9L)
  expect_equal(parse_count("twenty-two"), 22L)
  expect_equal(parse_count("18"), 18L)
  expect_equal(parse_count("a"), 1L)
  expect_true(is.na(parse_count("several")))
  expect_equal(count_in("in one out of eight samples collected"), 1L)
  expect_equal(count_in("background to high concentrations in 18 samples collected from"), 18L)
})

test_that("categories are found longest first and ranked", {
  c1 <- find_categories("background to very low concentrations, then low, then high")
  expect_equal(c1$cat, c("background", "very_low", "low", "high"))
  expect_equal(max_category(c("background", "very_low", "not_detected")), "very_low")
  expect_true(is.na(max_category(character(0))))
})

test_that("the heading patterns date a report, with and without a year", {
  expect_equal(find_report_date("Red Tide Status Update for October 30, 2026")$date, as.Date("2026-10-30"))
  h <- find_report_headings("REGIONAL RED TIDE SUMMARIES (August 4, 2006)\nRED TIDE STATUS REPORTS\nREGIONAL RED TIDE SUMMARIES (August 4)\nEast Region: No Event.")
  expect_equal(nrow(h), 2)
  expect_equal(as.character(h$date), c("2006-08-04", "2006-08-04"))
  h2 <- find_report_headings("Regional Red Tide Summaries (December 29)\nEast Region: No Event.", year_hint = 2011, month_hint = 1)
  expect_equal(as.character(h2$date), "2010-12-29")
  h3 <- find_report_headings("Midweek Red Tide Update (August 9, 2011)\nRegional Red Tide Summaries (August 5, 2011)\n")
  expect_equal(h3$format, c("midweek", "regional"))
})

test_that("county clauses follow the grammar of each era", {
  # categories before the county, counts, shared clauses
  a <- county_clauses("Over the past week, Karenia brevis was observed at background to low concentrations in nine samples collected from Pinellas County; background to medium concentrations in five samples collected from Hillsborough County; and background to very low concentrations in twenty samples collected from Manatee and Sarasota counties.")
  expect_equal(a$county, c("Pinellas", "Hillsborough", "Manatee", "Sarasota"))
  expect_equal(a$cat_max, c("low", "medium", "very_low", "very_low"))
  expect_equal(a$n_samples, c(9L, 5L, 20L, 20L))
  # a category after its county
  b <- county_clauses("One sample collected alongshore of Sarasota County contained very low concentrations of K. brevis and one sample collected inshore of Lee County contained background concentrations of K. brevis.")
  expect_equal(b$county, c("Sarasota", "Lee"))
  expect_equal(b$cat_max, c("very_low", "background"))
  expect_equal(b$qualifier, c("alongshore", "inshore"))
  # a negated sentence
  d <- county_clauses("Karenia brevis, the Florida red tide organism, was not detected in water samples collected this week alongshore of Pinellas, Hillsborough and Collier counties or offshore of Lee County.")
  expect_equal(d$county, c("Pinellas", "Hillsborough", "Collier", "Lee"))
  expect_true(all(d$cat_max == "not_detected"))
  # the current era without counts
  e <- county_clauses("In Northwest Florida over the past week, K. brevis was observed at background concentrations in Escambia County, background and low concentrations in Bay County, and background to high concentrations in Gulf County.")
  expect_equal(e$county, c("Escambia", "Bay", "Gulf"))
  expect_equal(e$cat_max, c("background", "low", "high"))
  # a forecast names counties but states nothing
  expect_equal(nrow(county_clauses("Forecasts predict southern movement of surface waters between southern Pinellas and northern Monroe counties over the next 3 days.")), 0)
})

test_that("impacts and bloom statements read yes, no and not stated", {
  expect_equal(impact_of(c("Fish kills were reported along Pinellas County on 1/12.", "Other text."), "fish kills?")$value, "yes")
  expect_equal(impact_of("No reports of fish kills suspected to be related to red tide were received over the past week.", "fish kills?")$value, "no")
  expect_equal(impact_of("Fish kills and respiratory irritation are possible between Sarasota and Collier counties.", "fish kills?")$value, "not_stated")
  expect_equal(bloom_statement_of("A bloom of the Florida red tide organism, Karenia brevis, persists in Southwest Florida.")$value, "yes")
  expect_equal(bloom_statement_of("Bloom concentrations (>100,000 cells/liter) were not observed in Florida this week.")$value, "no")
  expect_equal(bloom_statement_of("No bloom levels of red tide have been detected alongshore or inshore.")$value, "no")
})
