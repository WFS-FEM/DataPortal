# The style object: the display facts a bundle carries (style.json: units, the palette recipe, the
# band definition, the code vocabularies) laid under the portal's own style file (config/style/*.json:
# colors, sizes, labels, everything about the look). The style hash names the pre-render cache.

PLOT_VERSION <- "5"   # bump on any visual change of the plot functions; part of the cache key (5: the class histogram's axis scales with the month, issue #19)

#' A display label of a code from the style's label sets (labels$use, labels$fit_status); the code itself when unlabeled.
style_label <- function(style, set, code) {
  v <- style$labels[[set]][[code]]
  if (is.null(v)) code else v
}

#' The style entries that come from a bundle's style.json.
style_from_bundle <- function(bstyle) {
  bands <- bstyle$bands
  if (!is.null(bands)) bands$breaks <- as.numeric(bands$breaks)   # "Inf" arrives as Inf through jsonlite
  st <- list(units = bstyle$units, palette = bstyle$palette, bands = bands, codes = bstyle$codes)
  if (!is.null(bstyle$palettes)) st$palettes <- bstyle$palettes   # schema 1.1: the named palettes (the default is `palette`)
  st
}

#' A JSON style file as a list.
read_style_file <- function(file) {
  if (!file.exists(file)) stop("No style file: ", file, call. = FALSE)
  jsonlite::fromJSON(file, simplifyVector = TRUE)
}

#' Lay a style list over another, key by key, recursively (the portal file over the bundle facts).
merge_style <- function(base, over) {
  if (is.null(over)) return(base)
  utils::modifyList(base, over, keep.null = FALSE)
}

#' The palette as the pipeline draws it: the colors and the finite breaks image() needs. Color k
#' applies to the values breaks[k] < v <= breaks[k + 1], with v = 0 in color 1 (image()'s bins).
#' A "stops" palette (bundle schema 1.1): color stops by value, linear in RGB between them;
#' breaks = c(zero, eps, seq(first_band_top, last, step), Inf): exact zero, the one band up to
#' first_band_top (the color of that stop), one color per step at its midpoint, `above` from `last` up.
#' A "ramp" palette (schema 1.0): colors = c(colorRampPalette(anchors, bias)(401), above) and
#' breaks = c(zero, first_colored - 1, seq(first_colored, last, step), Inf).
#' colors_hex, when the bundle carries it, is taken as given (it is the same expansion).
palette_of <- function(pal) {
  b <- pal$breaks
  if (identical(pal$type, "stops")) {
    breaks <- c(b$zero, b$eps, seq(b$first_band_top, b$last, b$step), Inf)
    n <- length(breaks) - 1
    colors <- if (!is.null(pal$colors_hex) && length(pal$colors_hex) == n) pal$colors_hex else {
      mids <- (breaks[-(n + 1)] + pmin(breaks[-1], b$last)) / 2
      mids[1] <- b$zero; mids[2] <- b$first_band_top
      cols <- stops_color(pal$stops, mids)
      cols[n] <- toupper(pal$above)
      cols
    }
  } else if (identical(pal$type, "ramp")) {
    breaks <- c(b$zero, b$first_colored - 1, seq(b$first_colored, b$last, b$step), Inf)
    n_ramp <- length(breaks) - 2
    colors <- if (!is.null(pal$colors_hex) && length(pal$colors_hex) == n_ramp + 1) pal$colors_hex else
      c(grDevices::colorRampPalette(pal$anchors, bias = pal$bias)(n_ramp), pal$above)
  } else stop("Palette type \"", pal$type, "\" is not supported (stops, ramp)", call. = FALSE)
  breaks_img <- breaks; breaks_img[length(breaks_img)] <- 1e12   # image() needs finite breaks
  list(colors = colors, breaks = breaks, breaks_img = breaks_img)
}

#' The color of a "stops" palette at the values v: linear in RGB between the stops, the end stops beyond them.
stops_color <- function(stops, v) {
  ch <- grDevices::col2rgb(stops$color) / 255
  out <- vapply(1:3, function(k) stats::approx(stops$value, ch[k, ], xout = v, rule = 2)$y, numeric(length(v)))
  out <- matrix(out, ncol = 3)
  toupper(grDevices::rgb(out[, 1], out[, 2], out[, 3]))
}

#' The first 8 hex characters of the md5 of the canonical JSON of (plot_version, style, sizes). The
#' style's `palettes` (the named palettes of the bundle) stay out: a render depends on `palette` only,
#' so each palette has its own key (R/product.R, the variants) and changing one leaves the other's cache.
#' `palette_labels` (the names on the app's palette toggle) stay out too: no image carries them.
style_hash <- function(style, sizes = style$sizes, plot_version = PLOT_VERSION) {
  txt <- jsonlite::toJSON(list(plot_version = plot_version, style = style[setdiff(names(style), c("sizes", "palettes", "palette_labels"))], sizes = sizes),
                          auto_unbox = TRUE, digits = NA, null = "null", na = "null")
  tmp <- tempfile("stylehash_")
  on.exit(unlink(tmp))
  writeBin(charToRaw(as.character(txt)), tmp)
  substr(unname(tools::md5sum(tmp)), 1, 8)
}

#' Numbers for the count boxes: 1,234,567.
fmt_n <- function(x) format(x, big.mark = ",", trim = TRUE, scientific = FALSE)

#' Month titles from a yrmo, independent of the locale: "September 2018" (month_name), "Sep 2018" (month_short).
month_name <- function(yrmo) paste(month.name[as.integer(substr(yrmo, 5, 6))], substr(yrmo, 1, 4))
month_short <- function(yrmo) paste(month.abb[as.integer(substr(yrmo, 5, 6))], substr(yrmo, 1, 4))

#' Short numbers for the info box: 950, 12.3k, 310.5M, 1.2B.
fmt_big <- function(x) {
  one <- function(v) {
    if (is.na(v)) return("NA")
    a <- abs(v)
    if (a < 1e3) return(format(round(v), scientific = FALSE))
    u <- if (a < 1e6) c(1e3, "k") else if (a < 1e9) c(1e6, "M") else c(1e9, "B")
    s <- formatC(v / as.numeric(u[1]), digits = 1, format = "f")
    paste0(sub("[.]0$", "", s), u[2])
  }
  vapply(x, one, character(1))
}
