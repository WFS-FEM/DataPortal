# Render the one-page dashboard of one or more months as PNGs (R/plot_dashboard.R): the static test
# product of step P3 and a quick look at the style.
# Run from the repository root:
#   Rscript scripts/render_dashboard.R <product_id> <yrmo> [<yrmo> ...] [--out <dir>]
# Default output folder: docs/issue1_part1-visualization/figures/ (dashboard_<yrmo>.png).
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root", call. = FALSE)
})
args <- commandArgs(TRUE)
if (length(args) < 2) stop("Usage: Rscript scripts/render_dashboard.R <product_id> <yrmo> [<yrmo> ...] [--out <dir>]", call. = FALSE)
out_dir <- if ("--out" %in% args) args[which(args == "--out") + 1] else file.path(.root, "docs", "issue1_part1-visualization", "figures")
months <- setdiff(args[-1], c("--out", if ("--out" %in% args) args[which(args == "--out") + 1]))
for (f in list.files(file.path(.root, "R"), pattern = "[.]R$", full.names = TRUE)) source(f)
source(file.path(.root, "config", "products.R"))
def <- products[[args[1]]]
if (is.null(def)) stop("No product \"", args[1], "\" in config/products.R", call. = FALSE)
product <- make_product(def, read_bundle(file.path(data_root(.root), "data", def$bundle)), root = .root)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
sz <- product$style$sizes$dashboard
for (m in months) {
  f <- file.path(out_dir, sprintf("dashboard_%s.png", m))
  t0 <- Sys.time()
  render_png(f, width = sz$w * sz$res, height = sz$h * sz$res, res = sz$res, draw_dashboard(product, m))
  cat(sprintf("%s  %.1f s  %.0f KB\n", f, as.numeric(difftime(Sys.time(), t0, units = "secs")), file.info(f)$size / 1024))
}
