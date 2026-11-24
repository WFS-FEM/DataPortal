# The packages the application needs, checked up front (the pattern of RedTideMaps' rt_check_packages()).
# Runtime: shiny (which brings bslib, htmltools and jsonlite as its own imports; the three are called
# directly here, so they are named) and zip (the exports of a range of months, issue #2; no
# dependencies of its own). Optional at run time: gifski (the GIF animation of the exports, issue
# #15: offered only where it is installed). Build and tests: ragg (optional, faster PNGs and the
# TIFF and JPG exports on any build of R), testthat, png, pdftools (the tests read the text of the
# exported PDF back where it is installed). Deployment: rsconnect, only if a host needs it.
check_packages <- function(pkgs = c("shiny", "bslib", "jsonlite", "zip"), optional = c("ragg", "gifski", "testthat", "png", "pdftools", "rsconnect")) {
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing))
    stop("Missing package(s): ", paste(missing, collapse = ", "),
         "\nInstall with: install.packages(c(", paste0("\"", missing, "\"", collapse = ", "), "))", call. = FALSE)
  absent <- optional[!vapply(optional, requireNamespace, logical(1), quietly = TRUE)]
  if (length(absent)) message("Optional package(s) not installed: ", paste(absent, collapse = ", "))
  invisible(list(required = pkgs, optional_absent = absent))
}
