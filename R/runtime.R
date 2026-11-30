# One line about the machine the app runs on (issue #10), printed when the app starts, so that the
# log of a host answers what cannot be looked at there: the R it runs, the renderer, the font the
# pictures drawn at run time carry, whether the cache's folder can be written to (the lazy render
# writes there when a panel is missing), and whether a thumbnail drawn now is the cached file, byte
# for byte. The cache a deploy carries is drawn where the deploy is built; a region's pictures and
# the exports are drawn on the host. A host with another font, or another build of the renderer,
# draws them differently, and this line says so. No part of it can stop the app: a part that fails
# reads "unknown" with the reason. The line ends with the time it took, which is added to the app's
# start once per R process.

#' The line for the first of the products given (a list of products, as app.R builds them).
runtime_line <- function(products, root = ".") {
  p <- products[[1]]; t0 <- Sys.time()
  part <- function(expr) tryCatch(expr, error = function(e) paste0("unknown (", conditionMessage(e), ")"))
  renderer <- part(if (nzchar(system.file(package = "ragg"))) paste("ragg", utils::packageVersion("ragg")) else "the base png device (ragg is not installed)")
  font <- part({ f <- systemfonts::font_info("sans"); paste(f$family[1], f$style[1]) })
  writable <- part(if (file.access(cache_dir(p, root), 2) == 0) "yes" else "no")
  drawn <- part({
    kind <- if ("thumb" %in% cache_kinds(p)) "thumb" else cache_kinds(p)[1]
    m <- p$viewer_months[length(p$viewer_months)]
    tmp <- tempfile("runtime_"); dir.create(tmp)
    q <- p; q$data_root <- NULL   # drawn under the temporary folder, not into the cache
    f <- render_month(q, m, kind, tmp)
    cached <- cache_file(p, kind, m, root)
    same <- if (!file.exists(cached)) NA else identical(unname(tools::md5sum(f)), unname(tools::md5sum(cached)))
    unlink(tmp, recursive = TRUE)
    sprintf("the %s of %s drawn now is %s", kind, m, if (is.na(same)) "not in the cache to compare" else if (same) "the cached file" else "NOT the cached file")
  })
  sprintf("runtime: R %s.%s on %s; %s; font (sans) %s; the cache's folder can be written to: %s; %s; temporary folder %s; this line took %.2f s",
          R.version$major, R.version$minor, R.version$platform, renderer, font, writable, drawn, tempdir(),
          as.numeric(difftime(Sys.time(), t0, units = "secs")))
}
