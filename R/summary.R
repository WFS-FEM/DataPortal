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
#' With the view of a region (issue #19; R/region_view.R) the lines are the region's: the region
#' with its grid cells and their area; the maximum cell, the areas and the rank of the region, from
#' the region's table (the rank within the region's own record); then the clipping method and the
#' hull fill, which are the whole map's and say so.
#' @param row     the summary row of the month.
#' @param product the product (style; values and cells for the areas; summary for the rank).
#' @param view    NULL (the whole domain), or the view of a region (region_view()).
info_lines_redtide <- function(row, product, view = NULL) {
  st <- product$style
  fit <- if (!is.na(row$converged)) sprintf("fit %s", if (isTRUE(row$converged)) "converged" else "not converged") else style_label(st, "fit_status", row$fit_status)
  # a flagged hull footprint (the pipeline's flag on hull-served months) rides on the hull-fill line, so the box has the same number of lines every month
  if (isTRUE(row$hull_flagged)) fit <- sprintf("%s; footprint %s km, flagged", fit, fmt_n(round(row$hull_span_km)))
  hull <- switch(row$use,
    hybrid = , hybrid_modis = sprintf("%s cells (%s)", fmt_n(row$n_changed), fit),
    pred = if (row$n_pos > 0) sprintf("the whole map, no satellite (%s)", fit) else sprintf("none (%s; the map is zero)", fit),
    "none")
  out <- c(sprintf("Clipping method: %s", style_label(st, "use", row$use)),
           sprintf("Nearshore hull fill: %s", hull))
  if (!is.null(view)) return(info_lines_region(row, product, view, out))   # a region: its own numbers, then these two lines of the whole map
  v <- product$values[, row$yrmo]
  area <- function(th) {
    on <- !is.na(v) & v >= th
    sprintf("Area > %s: %s km2 (%s cells)", fmt_big(th), fmt_n(round(sum(product$cells$km2[on]))), fmt_n(sum(on)))
  }
  out <- c(out, if (!is.na(row$max_cell)) sprintf("Maximum cell: %s %s", fmt_big(row$max_cells), st$units) else "Maximum cell: none (the map is zero everywhere)",
           area(1e4), area(1e5), area(1e6))
  # always the same line, so the box keeps its height from month to month: NA when the map is zero
  S <- product$summary[product$summary$yrmo %in% product$viewer_months, ]
  c(out, if (nrow(S) && row$exposure > 0) sprintf("Exposure rank: %s of %s months", fmt_n(sum(S$exposure > row$exposure) + 1), fmt_n(nrow(S))) else "Exposure rank: NA")
}

#' The key-information lines of a month for a region (issue #19): eight lines, every number of the
#' region from the row of the region's table (monthly_table(): the maximum, the cells at or above
#' each threshold with their area, the total for the rank among the months of the table), so the
#' box says what the region's download says.
#' @param view   the view of the region (region_view()).
#' @param method the two lines of the whole map, the clipping method and the hull fill.
info_lines_region <- function(row, product, view, method) {
  st <- product$style; tab <- view$table; rr <- view$rr
  r <- view_row(view, row$yrmo)
  total <- product$total_column
  top <- r[[if ("max_cells" %in% names(r)) "max_cells" else "max_value"]]
  area <- function(t) sprintf("Area > %s: %s km2 (%s cells)", fmt_big(DATA_THRESHOLDS[[t]]), fmt_n(round(r[[paste0("km2_ge", t)]])), fmt_n(r[[paste0("n_ge", t)]]))
  c(sprintf("Region: %s in %s, %s km2", count_of(rr$n_cells, "grid cell"), view$label, fmt_n(round(rr$km2))),   # the sentence of the sidebar's line (region_status_tag())
    if (top > 0) sprintf("Maximum cell: %s %s", fmt_big(top), st$units) else "Maximum cell: none (the region is zero everywhere)",
    area("10k"), area("100k"), area("1M"),
    if (r[[total]] > 0) sprintf("Exposure rank: %s of %s months, in the region", fmt_n(sum(tab[[total]] > r[[total]]) + 1), fmt_n(nrow(tab))) else "Exposure rank: NA",
    sub(": ", " (whole map): ", method, fixed = TRUE))
}
