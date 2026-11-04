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

#' The key-information lines of a red tide month (named by the product definition).
#' @param row     the summary row of the month.
#' @param product the product (style, cells for the maximum's location).
info_lines_redtide <- function(row, product) {
  st <- product$style
  lab <- function(set, code) { v <- st$labels[[set]][[code]]; if (is.null(v)) code else v }
  method <- lab("use", row$use)
  if (isTRUE(row$hybrid_changed) && !is.na(row$n_changed)) method <- sprintf("%s (%s cells changed by the nearshore hull fill)", method, fmt_n(row$n_changed))
  out <- c(sprintf("Month: %s", format(as.Date(paste0(row$yrmo, "01"), "%Y%m%d"), "%B %Y")),
           sprintf("Method: %s", method))
  if (isTRUE(row$hull_flagged)) out <- c(out, sprintf("Hull footprint spans %s km (flagged)", fmt_n(round(row$hull_span_km))))
  fit <- lab("fit_status", row$fit_status)
  if (!is.na(row$converged)) fit <- sprintf("%s, %s", fit, if (isTRUE(row$converged)) "converged" else "not converged")
  out <- c(out, sprintf("Model: %s", fit))
  if (!is.null(row$n_samples) && !is.na(row$n_samples))
    out <- c(out, sprintf("FWC samples: %s (%s positive; %s at or above 10k, %s of them where the map is positive)",
                          fmt_n(row$n_samples), fmt_n(row$n_samples_pos), fmt_n(row$samples_ge10k), fmt_n(row$in_ge10k)))
  out <- c(out,
           sprintf("Total exposure: %s %s", fmt_big(row$exposure), st$units),
           sprintf("Positive cells: %s", fmt_n(row$n_pos)),
           sprintf("By class: %s", paste(sprintf("%s %s", fmt_n(as.integer(row[st$bands$columns])), st$bands$labels), collapse = ", ")),
           sprintf("At or above 10k: %s cells, %s km2", fmt_n(row$n_ge10k), fmt_n(round(row$km2_ge10k))))
  if (!is.na(row$max_cell)) {
    c <- product$cells[row$max_cell, ]
    out <- c(out, sprintf("Maximum: %s %s at %.2f, %.2f", fmt_big(row$max_cells), st$units, c$lon, c$lat))
  } else out <- c(out, "Maximum: none (the map is zero everywhere)")
  out
}
