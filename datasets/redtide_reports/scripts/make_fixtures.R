# The parser fixtures: stored copies chosen from raw/ (one or more per format era), copied into
# tests/testthat/fixtures/raw/ with their sidecars, and the parse of each written once to
# tests/testthat/fixtures/expected_reports.csv after a review by eye. The tests then hold the parsers
# to that table. Run from datasets/redtide_reports/:
#   Rscript scripts/make_fixtures.R [--from <raw root>] [--write-expected]
# --from names another raw root (a trial folder); --write-expected rewrites the expected table
# (only after the new output has been reviewed).
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
from <- opt("--from", ".")
dest <- "tests/testthat/fixtures/raw"
# the copies that make the fixture set: the file stems under raw/<source>/<yyyy>/
FIXTURES <- c(
  "fwc_web/2010/20100911_wb20100911005045",        # regional (FWRI format on the 2011-2018 URL), no bloom
  "fwc_web/2011/20110810_wb20110810205940",        # a midweek update beside the Friday report; a category after its county
  "fwc_web/2016/20160413_wb20160413021127",        # status format, a bloom with counts, fish kills and respiratory irritation
  "fwc_web/2024/20240916_wb20240916130731",        # current format, not observed statewide
  "fwc_web/2014/20140605_wb20140605210355",        # an empty page shell: no report
  "fwc_web/2001/20010409_wb20010409084331",        # the undated 2001 page ("Northwest status-No event."), dated by the capture
  "fwc_web/2003/20030210_wb20030210221038",        # "RED TIDE STATUS AS OF FEBRUARY 6, 2003" with region paragraphs, impacts stated
  "fwc_web/2009/20091022_wb20091022090143",        # a table of contents above two sections; a category after its county
  "fwc_web/2021/20210127_wb20210127234543",        # the 2021 page dated only by its map caption
  "fwc_govdelivery/2017/20170120_gd181cb1c",       # a bulletin with number words
  "fwc_govdelivery/2021/20211229_gd303278d",       # a current-format bulletin, one county, nothing else
  "noaa_habofs/2004/HAB20040112_200401_SFL",       # the experimental template
  "noaa_habofs/2018/HAB20180517_2018041_SFL")      # the geospatial template with the impacts block
missing <- FIXTURES[!file.exists(file.path(from, "raw", paste0(FIXTURES, ".txt")))]
if (length(missing)) stop("Fixture copies not found under ", from, "/raw: ", paste(missing, collapse = ", "), call. = FALSE)
for (fx in FIXTURES) {
  dir.create(file.path(dest, dirname(fx)), showWarnings = FALSE, recursive = TRUE)
  for (ext in c(".txt", ".json")) file.copy(file.path(from, "raw", paste0(fx, ext)), file.path(dest, paste0(fx, ext)), overwrite = TRUE)
  # the sidecar's text_path must point into the fixture folder
  js <- file.path(dest, paste0(fx, ".json"))
  m <- jsonlite::fromJSON(js, simplifyVector = FALSE)
  m$text_path <- file.path(dest, paste0(fx, ".txt"))
  write_json_lf(m, js)
}
cat("fixtures copied:", length(FIXTURES), "\n")
if (flag("--write-expected")) {
  rows <- list()
  for (fx in FIXTURES) {
    r <- parse_copy(file.path(dest, paste0(fx, ".json")))
    if (!nrow(r$reports)) { rows[[length(rows) + 1]] <- data.frame(fixture = fx, section = 0L, report_date = NA, era = NA, regions = NA, max_category = NA, bloom_statement = NA, counties_detected = NA, counties_bloom = NA, fish_kills = NA, fish_kill_counties = NA, respiratory = NA, respiratory_counties = NA, key_sentence = NA, county_categories = NA, parse_quality = NA, stringsAsFactors = FALSE); next }
    rep <- r$reports
    rows[[length(rows) + 1]] <- data.frame(fixture = fx, section = rep$section, rep[, c("report_date", "era", "regions", "max_category", "bloom_statement", "counties_detected", "counties_bloom", "fish_kills", "fish_kill_counties", "respiratory", "respiratory_counties", "key_sentence", "county_categories", "parse_quality")], stringsAsFactors = FALSE)
  }
  exp <- do.call(rbind, rows)
  write_csv_lf(exp, "tests/testthat/fixtures/expected_reports.csv")
  cat("expected table written:", nrow(exp), "rows\n")
  print(exp[, c("fixture", "section", "report_date", "era", "max_category", "fish_kills", "respiratory", "parse_quality")], row.names = FALSE)
}
