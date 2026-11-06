# Step 4 of the build: distinct reports from the parsed copies, then the monthly record and the
# notes folder data/ with its manifest. Run from datasets/redtide_reports/ after scripts/03_parse.R:
#   Rscript scripts/04_compile.R [--version 0.9.0] [--last 202610]
# Writes data/{meta.json, months.csv, month_regions.csv, reports.csv, report_counties.csv,
# copies.csv, sources.csv, third_party_links.csv, SCHEMA.md, manifest.csv} and
# checks/dedupe_groups.csv (every report with more than one copy and whether the copies agree).
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
version <- opt("--version", "0.9.0")
t0 <- Sys.time()
say <- function(...) cat(sprintf("[%5.0f s] ", as.numeric(difftime(Sys.time(), t0, units = "secs"))), sprintf(...), "\n", sep = "")

parsed <- read_csv_chr("hoard/parsed_reports.csv")
pcty <- if (file.exists("hoard/parsed_counties.csv")) read_csv_chr("hoard/parsed_counties.csv") else data.frame()
say("parsed rows %d (copies %d)", nrow(parsed), length(unique(parsed$copy_key)))
dd <- dedupe_reports(parsed)
reports <- dd$reports; copies <- dd$copies
say("distinct reports %d (FWC %d, NOAA %d); copies %d; reports with several copies %d, of which copies disagree %d",
    nrow(reports), sum(reports$publisher == "FWC-FWRI"), sum(reports$publisher == "NOAA NOS"), nrow(copies), sum(reports$n_copies > 1), sum(reports$copies_disagree))
# the county rows of the preferred copies, keyed by report_id
if (nrow(pcty)) {
  pcty$copy_id <- paste0(pcty$copy_key, "#", pcty$section)
  pref <- copies[copies$preferred == "yes", c("copy_id", "report_id")]
  cty <- merge(pcty, pref, by = "copy_id")
  cty <- cty[order(cty$report_date, cty$report_id), c("report_id", "region", "county", "cat_min", "cat_max", "n_samples", "qualifier", "verbatim")]
} else cty <- data.frame(report_id = character(0), region = character(0), county = character(0), cat_min = character(0), cat_max = character(0), n_samples = character(0), qualifier = character(0), verbatim = character(0))
months <- compile_months(reports, last_yrmo = opt("--last"))
mreg <- compile_month_regions(reports, cty, months)
sources <- sources_table(reports)
say("months %d: tiers %s", nrow(months), paste(names(table(months$coverage_tier)), table(months$coverage_tier), collapse = ", "))

# the notes folder
dir.create("data", showWarnings = FALSE)
rep_cols <- c("report_id", "source", "publisher", "report_date", "title", "era", "regions", "regions_none", "period_start", "period_end", "period_derived",
              "url", "archive_url", "archive_timestamp", "text_path", "section", "sha256_text", "n_chars", "bloom_statement", "bloom_reported", "max_category",
              "county_categories", "counties_detected", "counties_bloom", "fish_kills", "fish_kill_counties", "respiratory", "respiratory_counties",
              "key_sentence", "parser", "parser_version", "parse_quality", "parse_flags", "n_copies", "copy_ids", "copies_disagree")
rep_out <- reports[, rep_cols]
rep_out$copies_disagree <- ifelse(rep_out$copies_disagree, "yes", "no")
write_csv_lf(months, "data/months.csv")
write_csv_lf(mreg, "data/month_regions.csv")
write_csv_lf(rep_out, "data/reports.csv")
write_csv_lf(cty, "data/report_counties.csv")
write_csv_lf(copies, "data/copies.csv")
write_csv_lf(sources, "data/sources.csv")
tpl <- if (file.exists("checks/third_party_links.csv")) read_csv_chr("checks/third_party_links.csv") else data.frame(report_date = character(0), yrmo = character(0), host = character(0), url = character(0), note = character(0))
write_csv_lf(tpl, "data/third_party_links.csv")
invisible(file.copy("SCHEMA.md", "data/SCHEMA.md", overwrite = TRUE))
pv <- list(fwc = PARSER_VERSION_FWC, noaa = PARSER_VERSION_NOAA, extractor = EXTRACTOR_VERSION)
write_json_lf(notes_meta(version, months, rep_out, copies, sources, pv), "data/meta.json")
mf <- make_manifest("data")
say("data/: %d files, %s bytes", nrow(mf) + 1, format(sum(mf$bytes), big.mark = ","))
# the dedupe report
grp <- reports[reports$n_copies > 1, c("report_id", "report_date", "source", "n_copies", "copies_disagree", "max_category", "fish_kills", "respiratory", "copy_ids")]
write_csv_lf(grp, "checks/dedupe_groups.csv")
print(table(tier = months$coverage_tier, decade = paste0(substr(months$yrmo, 1, 3), "0s")))
say("done")
