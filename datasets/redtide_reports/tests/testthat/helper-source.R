# Source the dataset's functions for the tests. Run from the dataset root:
#   Rscript -e 'testthat::test_dir("tests/testthat")'
ds_root <- local({
  d <- getwd()
  for (i in 1:4) { if (file.exists(file.path(d, "SCHEMA.md")) && dir.exists(file.path(d, "R"))) return(normalizePath(d, winslash = "/")); d <- dirname(d) }
  stop("The tests must run from datasets/redtide_reports/ (or tests/, tests/testthat/)", call. = FALSE)
})
for (f in sort(list.files(file.path(ds_root, "R"), full.names = TRUE))) source(f)
fixture <- function(...) file.path(ds_root, "tests", "testthat", "fixtures", ...)
