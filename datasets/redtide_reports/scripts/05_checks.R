# Step 5 of the build: the review checks over data/. Run from datasets/redtide_reports/ after
# scripts/04_compile.R:
#   Rscript scripts/05_checks.R [--quick] [--liveness] [--crosscheck] [--audit]
# Always: the coverage by tier and year (checks/tiers_by_year.csv), the second extraction and its
# disagreements (checks/disagreements.csv, checks/second_extraction_summary.csv), the regression
# against the hand-made 17-month table (checks/regression_17month.csv; the third-party links it
# names go to checks/third_party_links.csv for the next compile). --liveness checks every URL
# (about an hour), --crosscheck runs R/crosscheck.R against the FWC sample database, --audit writes
# the stratified audit sample (checks/audit_sample.csv), or refreshes its parsed fields with the
# reviewer's notes carried when the file exists (read_audit_notes). --quick skips
# nothing that is always run; it is the name the monthly rebuild uses.
args <- commandArgs(TRUE)
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
t0 <- Sys.time()
say <- function(...) cat(sprintf("[%5.0f s] ", as.numeric(difftime(Sys.time(), t0, units = "secs"))), sprintf(...), "\n", sep = "")
dir.create("checks", showWarnings = FALSE)
months <- read_csv_chr("data/months.csv"); months$year <- as.integer(months$year)
reports <- read_csv_chr("data/reports.csv")
counties <- read_csv_chr("data/report_counties.csv")
copies <- read_csv_chr("data/copies.csv")

say("coverage by tier and year")
tby <- coverage_by_year(months)
write_csv_lf(tby, "checks/tiers_by_year.csv")
print(tby, row.names = FALSE)

say("the second extraction over %d FWC reports", sum(reports$publisher == "FWC-FWRI"))
se <- second_extraction_check(reports)
write_csv_lf(se[se$any_disagree, ], "checks/disagreements.csv", bom = TRUE)   # read in Excel
summ <- aggregate(cbind(n = 1, max_agree, fk_agree, ri_agree, counties_agree, any_disagree) ~ era, se, sum)
summ$pct_all_agree <- round(100 * (summ$n - summ$any_disagree) / summ$n)
write_csv_lf(summ, "checks/second_extraction_summary.csv")
print(summ, row.names = FALSE)

md <- "checks/regression_17month_source.md"
if (file.exists(md)) {
  say("the regression against the 17-month evidence table")
  rg <- regression_17month(md, reports, counties, copies)
  write_csv_lf(rg$table, "checks/regression_17month.csv")
  write_csv_lf(rg$links, "checks/third_party_links.csv")
  gd <- rg$table[rg$table$source_type == "fwc_govdelivery", ]
  say("  bulletins in the hand table %d: in the dataset %d, date match %d, quote found %d, county rows matched %d of %d, fish kills agree %d, respiratory agree %d",
      nrow(gd), sum(!is.na(gd$report_id)), sum(gd$date_match %in% TRUE), sum(gd$quote_found %in% TRUE), sum(gd$n_counties_match, na.rm = TRUE), sum(gd$n_counties_hand),
      sum(gd$fish_kills_hand == gd$fish_kills_ours, na.rm = TRUE), sum(gd$respiratory_hand == gd$respiratory_ours, na.rm = TRUE))
  print(gd[, c("month", "label", "report_id", "date_match", "quote_found", "n_counties_hand", "n_counties_match", "fish_kills_hand", "fish_kills_ours", "respiratory_hand", "respiratory_ours")], row.names = FALSE)
} else say("no checks/regression_17month_source.md: the regression is skipped")

if (flag("--liveness")) {
  say("liveness of %d report URLs and archive copies", length(unique(c(reports$url, reports$archive_url))))
  lv <- liveness_check(c(reports$url, reports$archive_url))
  write_csv_lf(lv, "checks/liveness.csv")
  print(table(lv$status, useNA = "ifany"))
}
if (flag("--crosscheck")) {
  if (file.exists("R/crosscheck.R")) { say("the cross-check against the FWC samples"); run_crosscheck(reports, counties) } else say("R/crosscheck.R not written yet")
}
if (flag("--audit")) {
  f <- "checks/audit_sample.csv"
  prev <- if (file.exists(f)) read_audit_notes(f) else NULL
  a <- audit_sample(reports, previous = prev)
  write_csv_lf(a, f, bom = TRUE)   # the byte-order mark so that Excel reads the quotes as UTF-8
  if (is.null(prev)) {
    say("audit sample written: %d reports in %d strata", nrow(a), length(unique(a$stratum)))
    print(table(a$stratum))
  } else say("audit sample rewritten: the same %d reports, the parsed fields refreshed, %d of Holden's entries carried",
             nrow(a), sum(nzchar(a$holden_ok) | nzchar(a$holden_note)))
}
say("done")
