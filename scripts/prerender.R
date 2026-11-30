# Pre-render the PNG cache of a product (R/cache.R): the placeholders, the series per metric and the
# panels of every viewer month, under cache/<bundle_id>/<key8>/, one folder per palette of the product. A second run renders only the
# years whose content changed. Run after a fetch, after a style change and after a code change that
# bumps PLOT_VERSION.
# Run from the repository root:
#   Rscript scripts/prerender.R <product_id> [--force] [--prune] [--months <yrmo,yrmo,...>]
#   --force   render every month again
#   --prune   delete the cache folders of other keys under cache/<bundle_id>/
#   --months  render these months only (a quick look)
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root", call. = FALSE)
})
args <- commandArgs(TRUE)
if (length(args) < 1) stop("Usage: Rscript scripts/prerender.R <product_id> [--force] [--prune] [--months <yrmo,...>]", call. = FALSE)
months <- if ("--months" %in% args) strsplit(args[which(args == "--months") + 1], ",")[[1]] else NULL
for (f in list.files(file.path(.root, "R"), pattern = "[.]R$", full.names = TRUE)) source(f)
source(file.path(.root, "config", "products.R"))
def <- products[[args[1]]]
if (is.null(def)) stop("No product \"", args[1], "\" in config/products.R", call. = FALSE)
t0 <- Sys.time()
product <- make_product(def, read_bundle(file.path(data_root(.root), "data", def$bundle)), root = .root)
cat(sprintf("%s: %d x %d values, %d viewer months, key %s, loaded in %.1f s\n", product$id, nrow(product$values), ncol(product$values),
            length(product$viewer_months), product$key, as.numeric(difftime(Sys.time(), t0, units = "secs"))))
# every palette of the product (bundle schema 1.1): the default with every panel, the others with the panels drawn in the map palette
for (nm in palette_names(product)) {
  pv <- with_palette(product, nm)
  if (length(palette_names(product)) > 1) cat(sprintf("palette %s: key %s\n", nm, pv$key))
  info <- prerender_product(pv, root = .root, force = "--force" %in% args, prune = "--prune" %in% args, months = months)
  cat(sprintf("renderer %s; %d rendered, %d up to date; per month %s ms; %s\n", info$renderer, info$n_rendered, info$n_skipped,
              if (is.na(info$seconds$per_month_ms)) "-" else info$seconds$per_month_ms, file.path(pv$cache, "cache_info.json")))
}
