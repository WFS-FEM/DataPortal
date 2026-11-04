# The product contract: a product is a bundle on the RedTideMaps bundle schema plus one of its layers.
# product_def() is the registry entry (config/products.R); make_product() (step P2) turns it, with
# the bundle read from data/<bundle_id>/, into the object every module consumes.

#' A product definition: validated fields, nothing read from disk.
#' @param id       the product id (a short identifier used in URLs and the cache folder).
#' @param name     the display name; short, the short form for tabs.
#' @param bundle   the bundle id (the folder data/<bundle_id>/).
#' @param layer    the layer id inside the bundle (layers.csv).
#' @param source   list(repo, path, branch): where scripts/fetch_bundle.R fetches the bundle from.
#' @param panels   the panels the product shows, among "map", "series", "bands", "samples", "thumbs", "info".
#' @param style_file the JSON file of display settings laid over the bundle's style.json.
#' @param info     the name of the function that writes the key-information lines of a month (R/summary.R).
product_def <- function(id, name, short = name, bundle, layer, source, panels, style_file, info) {
  chr1 <- function(x, what) if (!is.character(x) || length(x) != 1 || !nzchar(x)) stop("product_def: ", what, " must be one non-empty string", call. = FALSE)
  chr1(id, "id"); chr1(name, "name"); chr1(short, "short"); chr1(bundle, "bundle"); chr1(layer, "layer"); chr1(style_file, "style_file"); chr1(info, "info")
  if (!grepl("^[a-z][a-z0-9_]*$", id)) stop("product_def: id must be lowercase letters, digits and underscores: ", id, call. = FALSE)
  for (k in c("repo", "path", "branch")) chr1(source[[k]], paste0("source$", k))
  known <- c("map", "series", "bands", "samples", "thumbs", "info")
  if (!is.character(panels) || !all(panels %in% known)) stop("product_def: panels must be among ", paste(known, collapse = ", "), call. = FALSE)
  structure(list(id = id, name = name, short = short, bundle = bundle, layer = layer, source = source[c("repo", "path", "branch")],
                 panels = panels, style_file = style_file, info = info), class = "product_def")
}

#' The product definition whose bundle is bundle_id, from the registry (config/products.R).
find_product_by_bundle <- function(products, bundle_id) {
  hit <- Filter(function(p) identical(p$bundle, bundle_id), products)
  if (length(hit) == 0) stop("No product in config/products.R uses the bundle \"", bundle_id, "\"", call. = FALSE)
  hit[[1]]
}
