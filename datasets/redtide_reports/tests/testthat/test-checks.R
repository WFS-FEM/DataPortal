# The audit sample's round trip through a spreadsheet: the notes come back as typed whatever Excel
# did to the file, and a regenerated sample keeps the same reports with the notes carried.
mk_reports <- function() {
  data.frame(report_id = c("fwc_20181024", "fwc_20201223", "noaa_20111227_sw"), publisher = c("FWC-FWRI", "FWC-FWRI", "NOAA NOS"),
             report_date = c("2018-10-24", "2020-12-23", "2011-12-27"), source = c("fwc_web", "fwc_govdelivery", "noaa_habofs"), era = c("current", "current", "habofs"),
             text_path = c("raw/a.txt", "raw/b.txt", "raw/c.txt"), section = "1", url = "http://x", archive_url = NA_character_,
             max_category = c("high", "high", NA), county_categories = c("Pinellas:high-high:", "Lee:background-high:;Collier:background-high:", NA),
             bloom_statement = c("yes", "yes", NA), bloom_reported = c("yes", "yes", NA), fish_kills = "yes", fish_kill_counties = "Lee", respiratory = "no", respiratory_counties = "",
             key_sentence = c("Bloom concentrations persist on Florida’s Southwest coast.", "A patchy bloom persists.", "alongshore Lee County."),
             parse_flags = "", stringsAsFactors = FALSE)
}

test_that("an audit sample comes back from Excel with its notes as typed", {
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp))
  # Windows-1252 as Excel saves it: no quotes, m/d/yyyy dates, CRLF, a 0x92 apostrophe in the note
  bytes <- c(charToRaw("stratum,report_id,report_date,holden_ok,holden_note\r\ncurrent_bloom,fwc_20181024,10/24/2018,yes,Florida"), as.raw(0x92),
             charToRaw("s apostrophe\r\nnoaa,noaa_20111227_sw,12/27/2011,,\r\n"))
  writeBin(bytes, tmp)
  n <- read_audit_notes(tmp)
  expect_equal(names(n), c("stratum", "report_id", "holden_ok", "holden_note"))
  expect_equal(n$report_id, c("fwc_20181024", "noaa_20111227_sw"))
  expect_equal(n$holden_ok, c("yes", ""))
  expect_equal(n$holden_note, c("Florida’s apostrophe", ""))
  # UTF-8 with a byte-order mark, as write_csv_lf(bom = TRUE) writes it
  write_csv_lf(data.frame(stratum = "noaa", report_id = "noaa_20111227_sw", holden_ok = "no", holden_note = "Florida’s", stringsAsFactors = FALSE), tmp, bom = TRUE)
  expect_identical(readBin(tmp, "raw", 3), as.raw(c(0xef, 0xbb, 0xbf)))
  n2 <- read_audit_notes(tmp)
  expect_equal(names(n2)[1], "stratum")
  expect_equal(n2$holden_note, "Florida’s")
  expect_equal(read_csv_chr(tmp)$holden_note, "Florida’s")
})

test_that("a regenerated audit sample keeps the same reports and carries the notes", {
  r <- mk_reports()
  prev <- data.frame(stratum = c("noaa", "current_bloom"), report_id = c("noaa_20111227_sw", "fwc_20201223"), holden_ok = c("", "no"),
                     holden_note = c("", "duplicated counties"), stringsAsFactors = FALSE)
  a <- audit_sample(r, previous = prev)
  expect_equal(a$report_id, prev$report_id)
  expect_equal(a$stratum, prev$stratum)
  expect_equal(a$holden_ok, prev$holden_ok)
  expect_equal(a$holden_note, prev$holden_note)
  expect_equal(a$county_categories[2], "Lee:background-high:;Collier:background-high:")
  expect_equal(names(a), c(AUDIT_COLUMNS, "holden_ok", "holden_note"))
  expect_error(audit_sample(r, previous = data.frame(stratum = "x", report_id = "fwc_19990101", holden_ok = "", holden_note = "")), "no longer")
  # without a previous sample, the draw is stratified and seeded
  b <- audit_sample(r)
  expect_true(all(b$holden_ok == ""))
  expect_setequal(b$report_id, r$report_id)
})
