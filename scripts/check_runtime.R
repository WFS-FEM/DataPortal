# What a host can draw at run time (issue #10): the app serves pre-rendered PNGs, but the pictures of
# a chosen region, a missing panel and every export are drawn when asked, on the machine the app runs
# on. This script draws through the app's own writers, in a temporary folder, and reports: the
# packages behind the exports (ragg, gifski, ncdf4), the font, whether the app's folder can be
# written to, the panels of the last month (and whether each is the cached file, byte for byte), one
# export of every kind (PNG, TIFF, JPG, PDF, GIF) and one data download with the NetCDF file. It stops
# with a non-zero status at the first thing the host cannot do.
# Run it where the app runs, on the app's folder (the repository or the deployable folder; in a
# container: docker exec <name> Rscript /tmp/check_runtime.R /app):
#   Rscript scripts/check_runtime.R [<app_dir>]        (default: the current folder)
args <- commandArgs(TRUE)
app_dir <- normalizePath(if (length(args)) args[1] else getwd(), winslash = "/")
if (!file.exists(file.path(app_dir, "app.R")) || !dir.exists(file.path(app_dir, "R"))) stop("Not an app folder (no app.R and R/): ", app_dir, call. = FALSE)
setwd(app_dir)
say <- function(...) cat(sprintf(...), "\n", sep = "")
for (f in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(f)
check_packages(optional = character(0), asked = character(0))
source(file.path("config", "products.R"))
preset <- Sys.getenv("WFS_PORTAL_CONFIG", "")
if (!nzchar(preset)) preset <- if (file.exists("config/active.R")) "config/active.R" else "config/redtide.R"
source(preset, local = TRUE)

say("R %s on %s; app folder %s; preset %s (\"%s\")", paste(R.version$major, R.version$minor, sep = "."), R.version$platform, app_dir, preset, site$title)
opt <- c("ragg", "gifski", "ncdf4")
have <- nzchar(vapply(opt, function(p) system.file(package = p), character(1)))
say("packages behind the exports: %s", paste(sprintf("%s %s", opt, ifelse(have, vapply(opt, function(p) if (nzchar(system.file(package = p))) as.character(utils::packageVersion(p)) else "", character(1)), "NOT INSTALLED")), collapse = ", "))
if (!all(have)) stop("Not installed: ", paste(opt[!have], collapse = ", "), " (the app runs without them and offers fewer exports; a host of the portal carries all three)", call. = FALSE)
font <- tryCatch({ f <- systemfonts::font_info("sans"); sprintf("%s %s (%s)", f$family[1], f$style[1], f$path[1]) }, error = function(e) "unknown (systemfonts not available)")
say("the font of the pictures (sans): %s", font)
say("the app's folder can be written to: %s; the temporary folder: %s", if (file.access(app_dir, 2) == 0) "yes" else "no", tempdir())

tmp <- tempfile("runtime_check_"); dir.create(tmp)
is_png <- function(f) file.exists(f) && identical(readBin(f, "raw", 4), as.raw(c(0x89, 0x50, 0x4e, 0x47)))
timed <- function(what, expr) { t0 <- Sys.time(); v <- force(expr); list(value = v, s = as.numeric(difftime(Sys.time(), t0, units = "secs"))) }
for (id in site$products) {
  p <- make_product(products[[id]], read_bundle(data_path("data", products[[id]]$bundle)), root = ".")
  vm <- p$viewer_months; m <- vm[length(vm)]
  # the panels of the last month, drawn now as the lazy render and a region's pictures are (R/cache.R, render_month)
  q <- p; q$data_root <- NULL   # draw under the temporary folder, not into the cache
  r <- timed("panels", render_month(q, m, cache_kinds(q), tmp))
  drawn <- r$value
  if (!all(vapply(drawn, is_png, logical(1)))) stop("A panel of ", m, " was not written as a PNG", call. = FALSE)
  cached <- cache_file(p, names(drawn), m, ".")
  same <- ifelse(file.exists(cached), unname(tools::md5sum(drawn)) == unname(tools::md5sum(cached)), NA)
  say("%s, %s: %d panels drawn in %.1f s (%s); against the cache: %s", id, m, length(drawn), r$s,
      paste(sprintf("%s %.0f KB", names(drawn), file.info(drawn)$size / 1024), collapse = ", "),
      paste(sprintf("%s %s", names(drawn), ifelse(is.na(same), "not cached", ifelse(same, "identical", "DIFFERENT"))), collapse = ", "))
  # one export of every kind, through the functions the Export dialog calls (R/export.R)
  one <- function(what, format, from, to = from) {
    spec <- export_spec(p, what = what, format = format, from = from, to = to)
    if (!spec$ok) stop("export ", what, " ", format, ": ", spec$message, call. = FALSE)
    file <- file.path(tmp, spec$name)
    r <- timed(what, export_run(p, spec, file, root = "."))
    if (!file.exists(file) || file.info(file)$size < 1000) stop("export ", what, " ", format, " wrote no file", call. = FALSE)
    say("  export %-9s %-4s %s: %.0f KB in %.1f s", what, format, spec$name, file.info(file)$size / 1024, r$s)
  }
  one("map", "png", m); one("map", "tif", m); one("map", "jpg", m); one("dashboard", "png", m)
  one("pdf", "pdf", substr(m, 1, 4))   # the pages of the last year
  one("gif", "gif", vm[length(vm) - 2], m)
  # one data download with the NetCDF file (R/export_data.R)
  spec <- export_spec_data(p, from = vm[length(vm) - 11], to = m, items = c("monthly", "netcdf"))
  if (!spec$ok) stop("data download: ", spec$message, call. = FALSE)
  file <- file.path(tmp, spec$name)
  r <- timed("data", export_run_data(p, spec, file, root = "."))
  if (!file.exists(file) || file.info(file)$size < 1000) stop("the data download wrote no file", call. = FALSE)
  say("  data download with the NetCDF file %s: %.0f KB in %.1f s (checked before delivery)", spec$name, file.info(file)$size / 1024, r$s)
}
unlink(tmp, recursive = TRUE)
say("The host draws everything the app can be asked for.")
