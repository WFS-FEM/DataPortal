# Reading a data bundle (the RedTideMaps bundle schema 1.0; the SCHEMA.md inside every bundle).
# read_bundle() loads the tables and the metadata; read_layer() rebuilds a layer's cell x month
# matrix from its long-sparse year files and reads its summary. Nothing here knows about red tide:
# the layer, the columns and the display facts come from the bundle.

#' Read a bundle folder.
#' @param dir     the bundle folder (data/<bundle_id>/).
#' @param verify  check every file against manifest.csv first (verify_bundle, R/fetch.R).
#' @return list(id, dir, meta, grid, cells, months, layers, samples | NULL, style, fetched | NULL).
read_bundle <- function(dir, verify = TRUE) {
  for (f in c("meta.json", "style.json", "grid.csv", "months.csv", "layers.csv", "manifest.csv"))
    if (!file.exists(file.path(dir, f))) stop("Not a bundle folder (no ", f, "): ", dir, call. = FALSE)
  if (verify) {
    v <- verify_bundle(dir)
    if (!v$ok) stop("The bundle at ", dir, " does not match its manifest (", length(v$mismatched), " mismatched, ",
                    length(v$missing), " missing, ", length(v$extra), " extra); fetch it again.", call. = FALSE)
    if (v$normalized) warning("The bundle at ", dir, " matched its manifest only after removing carriage returns: a CRLF copy.", call. = FALSE)
  }
  meta  <- check_schema(dir)
  style <- jsonlite::fromJSON(file.path(dir, "style.json"), simplifyVector = TRUE)
  cells <- utils::read.csv(file.path(dir, "grid.csv"), stringsAsFactors = FALSE)
  for (k in c("water", "domain")) if (!is.logical(cells[[k]])) stop("grid.csv: ", k, " must be logical", call. = FALSE)
  months <- utils::read.csv(file.path(dir, "months.csv"), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
  layers <- utils::read.csv(file.path(dir, "layers.csv"), stringsAsFactors = FALSE)
  samples <- NULL
  if (!is.null(meta$samples)) {
    pat <- meta$samples$file_pattern
    years <- sort(unique(months$year))
    files <- file.path(dir, vapply(years, function(y) sub("<yyyy>", y, pat, fixed = TRUE), character(1)))
    files <- files[file.exists(files)]
    samples <- do.call(rbind, lapply(files, utils::read.csv, colClasses = c(year = "integer", month = "integer", cells = "numeric", lon = "numeric", lat = "numeric", cell = "integer", water = "logical"), stringsAsFactors = FALSE))
    rownames(samples) <- NULL
    samples <- cbind(yrmo = sprintf("%04d%02d", samples$year, samples$month), samples, stringsAsFactors = FALSE)
  }
  fetched <- if (file.exists(file.path(dir, "FETCH.json"))) jsonlite::fromJSON(file.path(dir, "FETCH.json")) else NULL
  list(id = meta$bundle_id, dir = dir, meta = meta, grid = meta$grid, cells = cells, months = months, layers = layers,
       samples = samples, style = style, fetched = fetched)
}

#' Read one layer: the values matrix (n_cells x n_months, NA off the domain, 0 where no row) and its summary.
read_layer <- function(bundle, layer_id) {
  row <- bundle$layers[bundle$layers$id == layer_id, ]
  if (nrow(row) != 1) stop("The bundle ", bundle$id, " has no layer \"", layer_id, "\" (layers: ", paste(bundle$layers$id, collapse = ", "), ")", call. = FALSE)
  if (!identical(row$encoding, "long_sparse")) stop("Layer encoding \"", row$encoding, "\" is not supported by this reader (long_sparse only)", call. = FALSE)
  months <- bundle$months$yrmo; n <- nrow(bundle$cells)
  years <- sort(unique(bundle$months$year))
  files <- file.path(bundle$dir, vapply(years, function(y) sub("<yyyy>", y, row$file_pattern, fixed = TRUE), character(1)))
  miss <- files[!file.exists(files)]
  if (length(miss)) stop("Missing values file(s): ", paste(basename(miss), collapse = ", "), call. = FALSE)
  vals <- do.call(rbind, lapply(files, utils::read.csv, colClasses = c(yrmo = "character", cell = "integer", value = "numeric"), stringsAsFactors = FALSE))
  rownames(vals) <- NULL
  if (nrow(vals)) {
    if (!all(vals$yrmo %in% months)) stop("A values row names a month outside months.csv", call. = FALSE)
    if (!all(bundle$cells$domain[vals$cell])) stop("A values row lies on a cell outside the data domain", call. = FALSE)
    if (anyDuplicated(paste(vals$yrmo, vals$cell))) stop("A (month, cell) pair repeats in the values files", call. = FALSE)
  }
  M <- matrix(0, n, length(months), dimnames = list(NULL, months))
  M[!bundle$cells$domain, ] <- NA
  if (nrow(vals)) M[cbind(vals$cell, match(vals$yrmo, months))] <- vals$value
  summary <- utils::read.csv(file.path(bundle$dir, row$summary_file), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
  if (!identical(summary$yrmo, months)) stop("The summary of layer ", layer_id, " does not hold the months of months.csv in order", call. = FALSE)
  list(values = M, summary = summary, layer = row, n_rows = nrow(vals))
}
