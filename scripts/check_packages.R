# Check that the packages the portal needs are installed, and print their versions.
# Run from the repository root: Rscript scripts/check_packages.R
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root: Rscript scripts/check_packages.R", call. = FALSE)
})
source(file.path(.root, "R", "packages.R"))
chk <- check_packages()
for (p in c(chk$required, setdiff(c("ragg", "gifski", "ncdf4", "testthat", "png", "pdftools", "rsconnect"), chk$optional_absent)))
  cat(sprintf("%-10s %s\n", p, as.character(utils::packageVersion(p))))
cat("R", paste(R.version$major, R.version$minor, sep = "."), "\n")
