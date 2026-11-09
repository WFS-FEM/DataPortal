# The monthly rebuild of the tables from whatever new copies arrived (the weekly snapshots, a new
# fetch): parse the copies without a row, recompile data/ and its manifest, run the quick checks.
# Run from datasets/redtide_reports/ (scripts/update.R of the portal calls it with --incremental):
#   Rscript scripts/rebuild.R [--incremental] [--version X.Y.Z] [--full]
# --incremental (default) parses only new copies; --full reparses everything (after a parser change).
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i < length(args)) args[i + 1] else default }
flag <- function(name) name %in% args
if (!file.exists("SCHEMA.md") || !dir.exists("R")) stop("Run from datasets/redtide_reports/", call. = FALSE)
rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
run <- function(what, script_args) {
  cat(sprintf("\n== %s\n", what))
  status <- system2(rscript, script_args, stdout = "", stderr = "")
  if (status != 0) stop(what, " failed; the rebuild stops here", call. = FALSE)
}
version <- opt("--version", if (file.exists("data/meta.json")) jsonlite::fromJSON("data/meta.json")$version else "0.9.0")
run("parse", c("scripts/03_parse.R", if (!flag("--full")) "--new"))
run("compile", c("scripts/04_compile.R", "--version", version))
run("checks", c("scripts/05_checks.R", "--quick"))
m <- jsonlite::fromJSON("data/meta.json")
cat(sprintf("\nRebuilt redtide_reports %s: %d reports, months %s to %s (built %s)\n", m$version, m$counts$n_reports, m$months$first, m$months$last, m$built_at))
cat(sprintf("   git add datasets/redtide_reports/raw datasets/redtide_reports/data datasets/redtide_reports/checks\n   git commit -m \"data: redtide_reports %s (reports through %s)\"\n", m$version, m$months$last))
