# The summary arithmetic of a month (the #18 count box of RedTideMaps) and the key-information lines.

#' The classes of the positive values: c(n_pos, one count per class), right-closed as the bundle defines them.
band_counts <- function(v, breaks = c(0, 1e3, 1e4, 1e5, 1e6, Inf)) {
  v <- v[!is.na(v) & v > 0]
  k <- cut(v, breaks, labels = FALSE, include.lowest = TRUE)
  c(length(v), tabulate(k, nbins = length(breaks) - 1))
}

#' The exposure of a map: the sum over the data domain, no area weighting.
exposure_of <- function(v, domain) sum(v[domain], na.rm = TRUE)

#' The count box of a map panel from its summary row: the exposure first, then the positives and the
#' classes with the labels of the style (k and M).
map_info_lines <- function(row, style) {
  cols <- style$bands$columns
  c(sprintf("exposure %s %s", fmt_n(signif(row$exposure, 3)), style$units),
    sprintf("%s positives", fmt_n(row$n_pos)),
    sprintf("%s %s", fmt_n(as.integer(row[cols])), style$bands$labels))
}

#' The count box of a samples panel from its summary row: the samples, the positives and the classes.
sample_info_lines <- function(row, style) {
  cols <- style$bands$sample_columns
  c(sprintf("%s samples", fmt_n(row$n_samples)),
    sprintf("%s positives", fmt_n(row$n_samples_pos)),
    sprintf("%s %s", fmt_n(as.integer(row[cols])), style$bands$labels))
}

#' The key-information lines of a red tide month (named by the product definition): what the count
#' boxes of the map and the samples panel do not show. The clipping method, the nearshore hull fill
#' (with the fit status), the hull footprint when flagged, the maximum cell, the area above 10k, 100k
#' and 1M (km2 and cells, summed over the cells at or above each threshold), the rank of the month's
#' exposure in the record.
#' @param row     the summary row of the month.
#' @param product the product (style; values and cells for the areas; summary for the rank).
info_lines_redtide <- function(row, product) {
  st <- product$style
  v <- product$values[, row$yrmo]
  area <- function(th) {
    on <- !is.na(v) & v >= th
    sprintf("Area > %s: %s km2 (%s cells)", fmt_big(th), fmt_n(round(sum(product$cells$km2[on]))), fmt_n(sum(on)))
  }
  fit <- if (!is.na(row$converged)) sprintf("fit %s", if (isTRUE(row$converged)) "converged" else "not converged") else style_label(st, "fit_status", row$fit_status)
  # a flagged hull footprint (the pipeline's flag on hull-served months) rides on the hull-fill line, so the box has the same number of lines every month
  if (isTRUE(row$hull_flagged)) fit <- sprintf("%s; footprint %s km, flagged", fit, fmt_n(round(row$hull_span_km)))
  hull <- switch(row$use,
    hybrid = , hybrid_modis = sprintf("%s cells (%s)", fmt_n(row$n_changed), fit),
    pred = if (row$n_pos > 0) sprintf("the whole map, no satellite (%s)", fit) else sprintf("none (%s; the map is zero)", fit),
    "none")
  out <- c(sprintf("Clipping method: %s", style_label(st, "use", row$use)),
           sprintf("Nearshore hull fill: %s", hull))
  out <- c(out, if (!is.na(row$max_cell)) sprintf("Maximum cell: %s %s", fmt_big(row$max_cells), st$units) else "Maximum cell: none (the map is zero everywhere)",
           area(1e4), area(1e5), area(1e6))
  # always the same line, so the box keeps its height from month to month: NA when the map is zero
  S <- product$summary[product$summary$yrmo %in% product$viewer_months, ]
  c(out, if (nrow(S) && row$exposure > 0) sprintf("Exposure rank: %s of %s months", fmt_n(sum(S$exposure > row$exposure) + 1), fmt_n(nrow(S))) else "Exposure rank: NA")
}
