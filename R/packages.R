# The packages the application needs, checked up front (the pattern of RedTideMaps' rt_check_packages()).
# Runtime: shiny (which brings bslib, htmltools and jsonlite as its own imports; the three are called
# directly here, so they are named) and zip (the exports of a range of months, issue #2; no
# dependencies of its own). Optional at run time: gifski (the GIF animation of the exports, issue
# #15: offered only where it is installed) and ncdf4 (the NetCDF file of the data downloads, issue
# #3: offered only where it is installed). Build and tests: ragg (optional, faster PNGs and the
# TIFF and JPG exports on any build of R), testthat, png, pdftools (the tests read the text of the
# exported PDF back where it is installed). Deployment: rsconnect, only if a host needs it.
# The packages of `optional` are loaded by the check. Those of `asked` are looked up without loading
# them: ncdf4 brings the NetCDF and HDF5 libraries, and loads inside a NetCDF download only
# (R/data_grids.R).
# `minimum` names the oldest version of a required package the portal runs on, as DESCRIPTION states
# it: shiny from 1.11.0, whose number fields can report on Enter or on leaving the field (the four
# edges of the bounding box on the Data Export page, issue #3).
check_packages <- function(pkgs = c("shiny", "bslib", "jsonlite", "zip"), optional = c("ragg", "gifski", "testthat", "png", "pdftools", "rsconnect"), asked = "ncdf4",
                           minimum = c(shiny = "1.11.0")) {
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing))
    stop("Missing package(s): ", paste(missing, collapse = ", "),
         "\nInstall with: install.packages(c(", paste0("\"", missing, "\"", collapse = ", "), "))", call. = FALSE)
  have <- vapply(intersect(names(minimum), pkgs), function(p) as.character(utils::packageVersion(p)), character(1))
  old <- names(have)[vapply(names(have), function(p) utils::compareVersion(have[[p]], minimum[[p]]) < 0, logical(1))]
  if (length(old))
    stop(paste(sprintf("%s %s is installed and %s or later is needed", old, have[old], minimum[old]), collapse = "; "),
         "\nInstall with: install.packages(c(", paste0("\"", old, "\"", collapse = ", "), "))", call. = FALSE)
  absent <- c(optional[!vapply(optional, requireNamespace, logical(1), quietly = TRUE)],
              asked[!nzchar(vapply(asked, function(p) system.file(package = p), character(1)))])
  if (length(absent)) message("Optional package(s) not installed: ", paste(absent, collapse = ", "))
  invisible(list(required = pkgs, optional_absent = absent))
}
