# The product contract: a product is a bundle on the RedTideMaps bundle schema plus one of its layers.
# product_def() is the registry entry (config/products.R); make_product() turns it, with the bundle
# read from data/<bundle_id>/, into the object every module consumes; validate_product() checks it.

#' The data root: the folder that holds what the portal reads and is not its code, in the layout of
#' the repository: data/<bundle_id>/ (the bundles), cache/ (the pre-rendered PNGs) and the notes
#' folders (datasets/<id>/data). It is the portal root, unless the environment variable WFS_PORTAL_DATA
#' names another folder (a mounted volume on a host; issue #10): the one setting to change for the data
#' to live apart from the app. The code, config/, www/ and ATTRIBUTION.md stay under the portal root.
#' This function alone reads the variable.
#' @param root the portal root, returned as it is when the variable is not set.
data_root <- function(root = ".") {
  d <- Sys.getenv("WFS_PORTAL_DATA", "")
  if (!nzchar(d)) return(root)
  if (!dir.exists(d)) stop("WFS_PORTAL_DATA names a folder that does not exist: ", d, call. = FALSE)
  normalizePath(d, winslash = "/")
}

#' A path under the data root: data_path("data", id) is data/<id> from the app's folder when
#' WFS_PORTAL_DATA is not set (the path as it always was), and <that folder>/data/<id> when it is.
data_path <- function(..., root = ".") {
  d <- data_root(root)
  if (identical(d, ".")) file.path(...) else file.path(d, ...)
}

#' A product definition: validated fields, nothing read from disk.
#' @param id       the product id (a short identifier used in URLs and the cache folder).
#' @param name     the display name; short, the short form for tabs.
#' @param bundle   the bundle id (the folder data/<bundle_id>/).
#' @param layer    the layer id inside the bundle (layers.csv).
#' @param source   list(repo, path, branch): where scripts/fetch_bundle.R fetches the bundle from.
#' @param panels   the panels the product shows, among "map", "series", "bands" (the class histogram), "dist" (the
#'                 value histogram), "samples", "thumbs", "info".
#' @param style_file the JSON file of display settings laid over the bundle's style.json.
#' @param info     the name of the function that writes the key-information lines of a month (R/summary.R).
#' @param notes    a notes folder (R/notes_read.R; relative to the data root, which is the portal root unless
#'                 WFS_PORTAL_DATA is set) for the "notes" panel, or NULL.
#' @param credit   the fixed wording of the footer of an exported figure (R/provenance.R), or NULL: a list with any of
#'                 `by` (who made the maps, the first line), `samples` (what the samples are called in the data line),
#'                 `sources` (the further parts of the data line, one string each) and `funding` (the last line).
product_def <- function(id, name, short = name, bundle, layer, source, panels, style_file, info, notes = NULL, credit = NULL) {
  chr1 <- function(x, what) if (!is.character(x) || length(x) != 1 || !nzchar(x)) stop("product_def: ", what, " must be one non-empty string", call. = FALSE)
  chr1(id, "id"); chr1(name, "name"); chr1(short, "short"); chr1(bundle, "bundle"); chr1(layer, "layer"); chr1(style_file, "style_file"); chr1(info, "info")
  if (!is.null(notes)) chr1(notes, "notes")
  if (!is.null(credit)) {
    fields <- c("by", "samples", "sources", "funding")
    if (!is.list(credit) || is.null(names(credit)) || !all(names(credit) %in% fields)) stop("product_def: credit must be a list with fields among ", paste(fields, collapse = ", "), call. = FALSE)
    for (k in setdiff(names(credit), "sources")) chr1(credit[[k]], paste0("credit$", k))
    if (!is.null(credit$sources) && (!is.character(credit$sources) || !all(nzchar(credit$sources)))) stop("product_def: credit$sources must be non-empty strings", call. = FALSE)
  }
  if (!grepl("^[a-z][a-z0-9_]*$", id)) stop("product_def: id must be lowercase letters, digits and underscores: ", id, call. = FALSE)
  for (k in c("repo", "path", "branch")) chr1(source[[k]], paste0("source$", k))
  known <- c("map", "series", "bands", "dist", "samples", "thumbs", "info", "notes")
  if (!is.character(panels) || !all(panels %in% known)) stop("product_def: panels must be among ", paste(known, collapse = ", "), call. = FALSE)
  if ("notes" %in% panels && is.null(notes)) stop("product_def: the notes panel needs a notes folder (notes = ...)", call. = FALSE)
  structure(list(id = id, name = name, short = short, bundle = bundle, layer = layer, source = source[c("repo", "path", "branch")],
                 panels = panels, style_file = style_file, info = info, notes = notes, credit = credit), class = "product_def")
}

#' The product definition whose bundle is bundle_id, from the registry (config/products.R).
find_product_by_bundle <- function(products, bundle_id) {
  hit <- Filter(function(p) identical(p$bundle, bundle_id), products)
  if (length(hit) == 0) stop("No product in config/products.R uses the bundle \"", bundle_id, "\"", call. = FALSE)
  hit[[1]]
}

#' One product definition per layer of a bundle (the Ecospace case: a species or a fleet per layer).
#' @param bundle_id the bundle; its layers.csv is read from data/<bundle_id>/ under the data root.
#' @param layers    the layer ids to include (NULL: all).
products_from_bundle <- function(bundle_id, source, panels, style_file, info, layers = NULL, root = ".", id_prefix = "") {
  lf <- file.path(data_root(root), "data", bundle_id, "layers.csv")
  if (!file.exists(lf)) stop("No layers.csv for the bundle ", bundle_id, " under data/", call. = FALSE)
  tab <- utils::read.csv(lf, stringsAsFactors = FALSE)
  if (!is.null(layers)) tab <- tab[tab$id %in% layers, ]
  out <- lapply(seq_len(nrow(tab)), function(i)
    product_def(id = paste0(id_prefix, tab$id[i]), name = tab$name[i], bundle = bundle_id, layer = tab$id[i],
                source = source, panels = panels, style_file = style_file, info = info))
  names(out) <- vapply(out, function(p) p$id, character(1))
  out
}

#' The months a viewer offers: the bundle's months without the placeholders.
viewer_months_of <- function(months) months$yrmo[!months$placeholder]

#' The union of the viewer months of several products, ascending (the shared month control).
union_months <- function(products) sort(unique(unlist(lapply(products, function(p) p$viewer_months))))

#' Build the product object every module consumes.
#' @param def    a product_def.
#' @param bundle the bundle read by read_bundle() (data/<def$bundle>/).
#' @param root   the portal root (the style file is relative to it).
#' @param data   the data root (the notes folder and the cache folder are relative to it): the portal
#'               root, unless WFS_PORTAL_DATA names another folder (data_root()). A product built on
#'               another folder carries it as `data_root`, and cache_dir() (R/cache.R) follows it.
make_product <- function(def, bundle, root = ".", data = data_root(root)) {
  if (!identical(bundle$id, def$bundle)) stop("The bundle ", bundle$id, " is not the product's (", def$bundle, ")", call. = FALSE)
  lay <- read_layer(bundle, def$layer)
  style <- merge_style(style_from_bundle(bundle$style), read_style_file(file.path(root, def$style_file)))
  geometry <- map_geometry(bundle$grid, bundle$cells, style)
  palette <- palette_of(style$palette)
  key <- style_hash(style)
  # the palette variants: the default (style$palette) under its name, then the bundle's other named
  # palettes (schema 1.1, style$palettes), each with its own render key and cache folder
  default_name <- if (!is.null(style$palette$name)) style$palette$name else "default"
  variants <- list()
  variants[[default_name]] <- list(palette = palette, key = key, cache = file.path("cache", def$bundle, key), spec = style$palette)
  for (nm in setdiff(names(style$palettes), default_name)) {
    st_v <- style; st_v$palette <- style$palettes[[nm]]
    key_v <- style_hash(st_v)
    variants[[nm]] <- list(palette = palette_of(st_v$palette), key = key_v, cache = file.path("cache", def$bundle, key_v), spec = st_v$palette)
  }
  info_fn <- get0(def$info, mode = "function")
  if (is.null(info_fn)) stop("The info function \"", def$info, "\" of product ", def$id, " is not defined", call. = FALSE)
  notes <- NULL
  if (!is.null(def$notes) && "notes" %in% def$panels) {
    nd <- file.path(data, def$notes)
    if (!dir.exists(nd)) stop("The notes folder of product ", def$id, " is missing: ", nd, " (build it, or drop \"notes\" from its panels)", call. = FALSE)
    notes <- read_notes(nd)
  }
  p <- list(id = def$id, name = def$name, short = def$short, bundle_id = def$bundle, layer = def$layer,
            grid = bundle$grid, cells = bundle$cells, months = bundle$months, viewer_months = viewer_months_of(bundle$months),
            values = lay$values, summary = lay$summary, n_rows = lay$n_rows,
            samples = if ("samples" %in% def$panels) bundle$samples else NULL,
            style = style, panels = def$panels, units = lay$layer$units, total_column = lay$layer$total_column,
            layer_name = lay$layer$name,   # the layer's own name in layers.csv (the long name of the variable in a NetCDF download)
            info = info_fn, geometry = geometry, palette = palette, key = key,
            cache = file.path("cache", def$bundle, key),
            palette_name = default_name, palette_default = default_name, variants = variants,
            origin = def$source[c("repo", "path", "branch")],
            notes = notes, credit = def$credit,
            source = list(bundle_id = bundle$id, schema_version = bundle$meta$schema_version,
                          ascii_commit = bundle$meta$source$ascii_commit, built_at = bundle$meta$build$built_at,
                          samples_to = if (is.null(bundle$meta$samples)) NULL else bundle$meta$samples$date_to,
                          fetched_commit = if (is.null(bundle$fetched)) NULL else bundle$fetched$commit,
                          fetched_at = if (is.null(bundle$fetched)) NULL else bundle$fetched$fetched_at,
                          notes_id = if (is.null(notes)) NULL else notes$meta$notes_id,
                          notes_version = if (is.null(notes)) NULL else notes$meta$version,
                          notes_built_at = if (is.null(notes)) NULL else notes$meta$built_at,
                          notes_last = if (is.null(notes)) NULL else notes$meta$months$last))
  if (!("samples" %in% def$panels) || is.null(p$samples)) p$panels <- setdiff(p$panels, "samples")
  if (is.null(p$notes)) p$panels <- setdiff(p$panels, "notes")
  if (is.null(p$style$bands)) p$panels <- setdiff(p$panels, "bands")
  if (!identical(data, root)) p$data_root <- data   # the data lives apart from the code: the cache is under this folder
  validate_product(p)
  p
}

#' The names of a product's palettes, the default first.
palette_names <- function(product) names(product$variants)

#' The display label of a palette: the style's palette_labels entry, else its name.
palette_label <- function(product, name) {
  v <- product$style$palette_labels[[name]]
  if (is.null(v)) name else v
}

#' TRUE when the product object is a non-default palette variant (with_palette).
is_alt_palette <- function(product) !identical(product$palette_name, product$palette_default)

#' The product drawn in another of its palettes: the same object with that palette, its render key and
#' its cache folder. Only the panels that carry the map colors differ between palettes (R/cache.R,
#' PALETTE_KINDS); the others are read from the default palette's cache.
with_palette <- function(product, name) {
  if (is.null(name) || identical(name, product$palette_name)) return(product)
  v <- product$variants[[name]]
  if (is.null(v)) stop("The product ", product$id, " has no palette \"", name, "\" (", paste(palette_names(product), collapse = ", "), ")", call. = FALSE)
  product$palette <- v$palette; product$key <- v$key; product$cache <- v$cache
  product$style$palette <- v$spec
  product$palette_name <- name
  product
}

#' Checks of a product object; stops with the first problem.
validate_product <- function(p) {
  req <- c("cell", "row", "col", "lon", "lat", "water", "domain", "km2")
  miss <- setdiff(req, names(p$cells))
  if (length(miss)) stop("grid.csv lacks the required column(s): ", paste(miss, collapse = ", "), call. = FALSE)
  if (nrow(p$cells) != nrow(p$values)) stop("grid.csv and the values matrix disagree on the number of cells", call. = FALSE)
  if (nrow(p$months) != ncol(p$values)) stop("months.csv and the values matrix disagree on the number of months", call. = FALSE)
  m <- p$months
  exp <- sprintf("%04d%02d", rep(m$year[1]:m$year[nrow(m)], each = 12), 1:12)
  if (m$month[1] != 1 || m$month[nrow(m)] != 12 || !identical(m$yrmo, exp)) stop("months.csv is not a contiguous January-to-December sequence", call. = FALSE)
  if (anyDuplicated(m$yrmo)) stop("months.csv repeats a month", call. = FALSE)
  if (!identical(is.na(p$values[, 1]), !p$cells$domain)) stop("the values matrix is NA somewhere other than off the domain", call. = FALSE)
  need <- c(p$total_column, if (!is.null(p$style$series)) names(p$style$series$metrics), if (!is.null(p$style$bands)) p$style$bands$columns)
  miss <- setdiff(need, names(p$summary))
  if (length(miss)) stop("the summary lacks the column(s) the style names: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!is.null(p$style$bands) && !all(rowSums(p$summary[, p$style$bands$columns, drop = FALSE]) == p$summary$n_pos))
    stop("the summary's classes do not sum to n_pos", call. = FALSE)
  if (length(p$palette$colors) != length(p$palette$breaks) - 1) stop("the palette has ", length(p$palette$colors), " colors for ", length(p$palette$breaks) - 1, " intervals", call. = FALSE)
  invisible(TRUE)
}
