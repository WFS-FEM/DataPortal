# Step 3 of the build: parse every stored copy under raw/ into one row per report found (a page
# capture may hold a midweek update beside the Friday report) and one row per county clause.
# Run from datasets/redtide_reports/ after scripts/02_fetch.R:
#   Rscript scripts/03_parse.R [--sources fwc_web,fwc_govdelivery,noaa_habofs] [--new] [--limit N]
# --new parses only the copies that have no row yet (the monthly rebuild). Writes
# hoard/parsed_reports.csv and hoard/parsed_counties.csv (the inputs of scripts/04_compile.R) and
# checks/parse_summary.csv (parse_quality by source, era and year).
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
for (f in list.files("R", full.names = TRUE)) source(f)
sources <- strsplit(opt("--sources", "fwc_web,fwc_govdelivery,noaa_habofs"), ",")[[1]]
limit <- as.integer(opt("--limit", "0"))
t0 <- Sys.time()
say <- function(...) cat(sprintf("[%5.0f s] ", as.numeric(difftime(Sys.time(), t0, units = "secs"))), sprintf(...), "\n", sep = "")

js <- list.files("raw", pattern = "\\.json$", recursive = TRUE, full.names = TRUE)
js <- js[basename(dirname(dirname(js))) %in% sources]
old_r <- if (flag("--new") && file.exists("hoard/parsed_reports.csv")) read_csv_chr("hoard/parsed_reports.csv") else data.frame()
old_c <- if (flag("--new") && file.exists("hoard/parsed_counties.csv")) read_csv_chr("hoard/parsed_counties.csv") else data.frame()
if (nrow(old_r)) js <- js[!(sub("\\.json$", ".txt", js) %in% old_r$text_path)]
if (limit > 0) js <- head(js, limit)
say("%d copies to parse%s", length(js), if (nrow(old_r)) sprintf(" (%d already parsed)", length(unique(old_r$text_path))) else "")
reports <- list(); counties <- list(); failed <- character(0); empty <- character(0)
for (i in seq_along(js)) {
  r <- tryCatch(parse_copy(js[i]), error = function(e) { message("  ERROR ", js[i], ": ", conditionMessage(e)); NULL })
  if (is.null(r)) { failed <- c(failed, js[i]); next }
  if (!nrow(r$reports)) { empty <- c(empty, js[i]); next }
  reports[[length(reports) + 1]] <- r$reports
  if (nrow(r$counties)) counties[[length(counties) + 1]] <- r$counties
  if (i %% 200 == 0 || i == length(js)) say("  %d/%d (reports %d, no report %d, failed %d)", i, length(js), sum(vapply(reports, nrow, integer(1))), length(empty), length(failed))
}
rep <- do.call(rbind, reports); cty <- do.call(rbind, counties)
if (nrow(old_r)) { rep <- rbind(old_r, rep[names(old_r)]); cty <- rbind(old_c, cty[names(old_c)]) }
rep <- rep[order(rep$source, rep$report_date, rep$copy_key, rep$section), ]
dir.create("hoard", showWarnings = FALSE); dir.create("checks", showWarnings = FALSE)
write_csv_lf(rep, "hoard/parsed_reports.csv")
write_csv_lf(cty, "hoard/parsed_counties.csv")
if (length(empty)) write_text_lf(empty, "checks/copies_without_report.txt")
if (length(failed)) write_text_lf(failed, "checks/copies_failed.txt")
# the summary: quality by source, era and year
rep$year <- substr(rep$report_date, 1, 4)
summ <- aggregate(cbind(n = 1, full = parse_quality == "full", partial = parse_quality == "partial", text_only = parse_quality == "text_only") ~ source + era + year, rep, sum)
summ <- summ[order(summ$source, summ$year, summ$era), ]
write_csv_lf(summ, "checks/parse_summary.csv")
by_era <- aggregate(cbind(n = 1, full = parse_quality == "full") ~ source + era, rep, sum)
by_era$pct_full <- round(100 * by_era$full / by_era$n)
print(by_era, row.names = FALSE)
fl <- unlist(strsplit(rep$parse_flags[nzchar(rep$parse_flags)], ";"))
if (length(fl)) { cat("flags:\n"); print(sort(table(sub(":.*$", "", fl)), decreasing = TRUE)) }
say("reports %d, county rows %d, copies without a report %d, failed %d", nrow(rep), if (is.null(cty)) 0 else nrow(cty), length(empty), length(failed))
say("done")
