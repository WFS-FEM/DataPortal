# The pre-render cache: every per-month panel of a product rendered once to PNG under
# cache/<bundle_id>/<key8>/ (key8 = the style hash of the product: PLOT_VERSION, the style, the sizes),
# the series once per metric with its geometry for the app's CSS month line, a placeholder thumbnail
# for the ends of the record. A year is re-rendered when the digest of its content (the values, the
# summary rows and the samples of the year) differs from the one recorded in the cache manifest, so a
# monthly update renders the current year only. A missing panel renders lazily on first use
# (cache_month_files); the app never fails for want of a PNG.
#
# Layout of a cache folder:
#   main/<yrmo>.png  thumb/<yrmo>.png  hist/<yrmo>.png  dist/<yrmo>.png  samples/<yrmo>.png   one per viewer month
#   thumb/none.png                                                                            the placeholder at the ends
#   series_<metric>.png  series_geometry.json                                                 once per metric
#   map_geometry.json                                                                         the plot region of the main map (the hover)
#   manifest.csv                                                                              kind, yrmo, year, file, bytes, digest
#   cache_info.json                                                                           the build report
#
# A product with several palettes (bundle schema 1.1; R/product.R, with_palette) has one folder per
# palette. The folder of a non-default palette holds only the kinds that carry the map colors
# (PALETTE_KINDS: main, thumb, dist); the class histogram, the samples and the series do not change
# with the palette and are read from the default palette's folder.

CACHE_KINDS <- c("main", "thumb", "hist", "dist", "samples")
PALETTE_KINDS <- c("main", "thumb", "dist")   # the kinds drawn in the map palette

#' The cache folder of a product under a root: under the product's own data root when it has one (a
#' product built with WFS_PORTAL_DATA set; R/product.R, make_product()), whatever the root given.
cache_dir <- function(product, root = ".") file.path(if (is.null(product$data_root)) root else product$data_root, product$cache)

#' The file of one panel of one month: cache/<bundle_id>/<key8>/<kind>/<yrmo>.png.
cache_file <- function(product, kind, yrmo, root = ".") file.path(cache_dir(product, root), kind, paste0(yrmo, ".png"))

#' The URL of a panel for the app (addResourcePath("cache", "cache") in app.R): immutable, the key in the path.
cache_url <- function(product, kind, yrmo) paste(product$cache, kind, paste0(yrmo, ".png"), sep = "/")

#' The file and the URL of a series image.
series_file <- function(product, metric, root = ".") file.path(cache_dir(product, root), sprintf("series_%s.png", metric))
series_url <- function(product, metric) paste(product$cache, sprintf("series_%s.png", metric), sep = "/")

#' The kinds a product needs: its panels ("map" -> main, "thumbs" -> thumb, "bands" -> hist, "dist", "samples");
#' for a non-default palette variant, those of them drawn in the map palette.
cache_kinds <- function(product) {
  k <- c(map = "main", thumbs = "thumb", bands = "hist", dist = "dist", samples = "samples")
  kinds <- unname(k[intersect(names(k), product$panels)])
  if (is_alt_palette(product)) intersect(kinds, PALETTE_KINDS) else kinds
}

#' The md5 of a character vector (its lines joined by LF), through a temporary file (no digest package).
md5_of_text <- function(x) {
  tmp <- tempfile("cache_digest_")
  on.exit(unlink(tmp))
  writeBin(charToRaw(paste(x, collapse = "\n")), tmp)
  unname(tools::md5sum(tmp))
}

#' The content digest of every year of a product: the positive values of its months (cell, %.17g),
#' its summary rows and its sample rows. Named by year. Independent of the file layout of the bundle,
#' so a fixture and a real bundle digest the same way, and of the R version (text, not serialize()).
year_digests <- function(product) {
  years <- sort(unique(product$months$year))
  vapply(as.character(years), function(y) {
    m <- product$months$yrmo[product$months$year == as.integer(y)]
    V <- product$values[, m, drop = FALSE]
    pos <- which(!is.na(V) & V > 0)
    lines <- c(sprintf("v %d %.17g", pos, V[pos]))
    S <- product$summary[product$summary$yrmo %in% m, , drop = FALSE]
    lines <- c(lines, "summary", vapply(seq_len(nrow(S)), function(i) paste(vapply(S[i, ], function(x) if (is.numeric(x)) sprintf("%.17g", x) else as.character(x), character(1)), collapse = ","), character(1)))
    if (!is.null(product$samples)) {
      P <- product$samples[product$samples$yrmo %in% m, c("yrmo", "cells", "lon", "lat"), drop = FALSE]
      lines <- c(lines, "samples", sprintf("%s %.17g %.17g %.17g", P$yrmo, P$cells, P$lon, P$lat))
    }
    md5_of_text(lines)
  }, character(1))
}

#' The label of a month for titles: 2018-09.
month_label <- function(yrmo) paste0(substr(yrmo, 1, 4), "-", substr(yrmo, 5, 6))

#' The margins of the panels in lines (bottom, left, top, right), by kind: the same for every month, so
#' the main map's plot region can be measured once (measure_map_region).
PANEL_MAR <- list(main = c(0.6, 0.6, 2.2, 5.0), thumb = c(0.4, 0.4, 1.8, 0.4), hist = c(3.4, 4.6, 2.4, 0.8),
                  dist = c(3.6, 4.6, 2.4, 0.8), samples = c(0.6, 0.6, 2.0, 0.6), series = c(2.8, 4.4, 2.2, 1.2))

#' Draw one panel of one month on the current device (the same look as the dashboard's panels).
#' The class histogram's axis scales with the month (Holden, 28 Nov 2026; PLOT_VERSION 5): until
#' then it was fixed over the record, and a month of a few cells showed no bar.
draw_panel <- function(product, kind, yrmo) {
  p <- product; st <- p$style; g <- p$geometry
  row <- p$summary[p$summary$yrmo == yrmo, ]
  if (nrow(row) != 1) stop("No summary row for ", yrmo, call. = FALSE)
  if (is.null(PANEL_MAR[[kind]])) stop("Unknown panel kind: ", kind, call. = FALSE)
  par(mar = PANEL_MAR[[kind]])
  switch(kind,
    main = draw_map(p$values[, yrmo], g, p$palette, st, main = month_name(yrmo), info = map_info_lines(row, st),
                    info_pos = st$map$info$position, info_inset = st$map$info$inset, cbar = TRUE),
    thumb = draw_map(p$values[, yrmo], g, p$palette, st, main = month_short(yrmo), cbar = FALSE, cex_main = 0.85 * st$text$cex_main),
    hist = draw_bands(row, st),
    dist = draw_dist(p$values[, yrmo], p$palette, st),
    samples = {
      pts <- if (is.null(p$samples)) NULL else p$samples[p$samples$yrmo == yrmo, ]
      draw_samples(pts, g, st, main = sprintf("FWC samples, %s", month_name(yrmo)), row = row)
    },
    stop("Unknown panel kind: ", kind, call. = FALSE))
  invisible(NULL)
}

#' Measure the plot region of the main map as the cache renders it: a device of the main panel's size
#' with its margins and the empty map frame, nothing drawn; returns the normalized device coordinates
#' of the plot region (plt), its user limits (usr) and the pixel size. The app's hover (www/hover.js)
#' turns a pointer position on the image into a longitude and latitude from them.
measure_map_region <- function(product) {
  sz <- panel_size(product, "main"); g <- product$geometry
  tmp <- tempfile("map_region_", fileext = ".png")
  on.exit(unlink(tmp))
  region <- NULL
  render_png(tmp, sz$w, sz$h, sz$res, { par(mar = PANEL_MAR$main); map_frame(g); region <- list(plt = par("plt"), usr = par("usr")) })
  c(region, list(w = sz$w, h = sz$h))
}

#' Measure the count box of the main map as the cache draws it (issue #19, step 3): where the box
#' sits in the image and where its lines stand, so that the Dashboard can lay the count box of a
#' region over it, in place (R/region_view.R). The legend() call of draw_map() (R/plot_map.R) is
#' repeated here without plotting, on the device and in the frame of the main panel, for every
#' viewer month, and the largest rectangle is kept: the box grows with its longest line, so the
#' one of the month with the largest numbers holds every month's text. Nothing is drawn and no PNG
#' of the cache changes.
#' @param at where it is measured: "prerender", on the machine that draws the PNGs, whose fonts are
#'   the fonts of the pictures; "start", by the app, when the cache was built before this existed
#'   (the fonts may then differ a little: the box laid over takes a margin).
#' @return list(left, right, top, bottom, text_left, first, pitch, font, lines, months, at): the
#'   rectangle and the left edge of the text as fractions of the image's width, from the left, and
#'   of its height, from the top; the middle of the first line and the distance between two lines,
#'   fractions of the height; the text's size in pixels of the image; the number of lines.
measure_info_box <- function(product, at = "prerender") {
  st <- product$style; g <- product$geometry; sz <- panel_size(product, "main")
  vm <- product$viewer_months
  S <- product$summary[match(vm, product$summary$yrmo), , drop = FALSE]
  pos <- if (is.null(st$map$info$position)) "left" else st$map$info$position        # the defaults of draw_map()
  inset <- if (is.null(st$map$info$inset)) 0.01 else st$map$info$inset
  tmp <- tempfile("map_info_", fileext = ".png")
  on.exit(unlink(tmp))
  out <- NULL
  render_png(tmp, sz$w, sz$h, sz$res, {
    par(mar = PANEL_MAR$main); map_frame(g)
    plt <- par("plt"); usr <- par("usr")
    fx <- function(x) plt[1] + (x - usr[1]) / (usr[2] - usr[1]) * (plt[2] - plt[1])
    fy <- function(y) 1 - (plt[3] + (y - usr[3]) / (usr[4] - usr[3]) * (plt[4] - plt[3]))   # from the top of the image
    L <- lapply(seq_along(vm), function(i) legend(pos, legend = map_info_lines(S[i, ], st), bty = "o", cex = st$text$cex_info, inset = inset, x.intersp = 0.3, y.intersp = 0.9, plot = FALSE))
    R <- vapply(L, function(l) c(fx(l$rect$left), fx(l$rect$left + l$rect$w), fy(l$rect$top), fy(l$rect$top - l$rect$h), fx(min(l$text$x))), numeric(5))
    y <- fy(L[[1]]$text$y); n <- length(y)
    out <- list(left = min(R[1, ]), right = max(R[2, ]), top = min(R[3, ]), bottom = max(R[4, ]), text_left = min(R[5, ]), first = y[1],
                pitch = if (n > 1) y[2] - y[1] else 0.9 * st$text$cex_info * par("cra")[2] / sz$h,
                font = st$text$cex_info * par("cex") * par("ps") * sz$res / 72, lines = n, months = length(vm), at = at)
  })
  out
}

#' The geometry of the main map as the pre-render writes it to map_geometry.json: the plot region
#' (measure_map_region()) and, under `info`, the count box (measure_info_box()).
measure_map_geometry <- function(product, at = "prerender") c(measure_map_region(product), list(info = measure_info_box(product, at)))

#' The geometries measured by the app for a cache folder it could not write to: kept for the
#' process, so that they are measured once.
MAP_GEOMETRY_MEMO <- new.env(parent = emptyenv())

#' The plot region of the main map from the cache folder (map_geometry.json, written by the pre-render),
#' with the count box under `info`; measured and written now when the file is missing, and the count
#' box alone when the file has none (a cache built before either existed). A folder that cannot be
#' written keeps its file: what was measured is then kept for the process.
map_region <- function(product, root = ".") {
  f <- file.path(cache_dir(product, root), "map_geometry.json")
  region <- if (file.exists(f)) jsonlite::fromJSON(f, simplifyVector = TRUE) else NULL
  if (!is.null(region$info)) return(region)
  if (!is.null(MAP_GEOMETRY_MEMO[[f]])) return(MAP_GEOMETRY_MEMO[[f]])
  region <- if (is.null(region)) measure_map_geometry(product, at = "start") else c(region, list(info = measure_info_box(product, at = "start")))
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  if (inherits(tryCatch(write_json_lf(region, f), error = function(e) e, warning = function(w) w), "condition")) MAP_GEOMETRY_MEMO[[f]] <- region
  region
}

#' The device size of a kind from the style: list(w, h, res) in pixels.
panel_size <- function(product, kind) {
  key <- c(main = "main", thumb = "thumb", hist = "hist", dist = "dist", samples = "samples", series = "series")[[kind]]
  sz <- product$style$sizes[[key]]
  if (is.null(sz)) stop("The style has no size for ", kind, call. = FALSE)
  sz
}

#' Render the panels of one month to the cache; returns the files written (named by kind).
render_month <- function(product, yrmo, kinds = cache_kinds(product), root = ".") {
  out <- character(0)
  for (k in kinds) {
    f <- cache_file(product, k, yrmo, root)
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    sz <- panel_size(product, k)
    render_png(f, sz$w, sz$h, sz$res, draw_panel(product, k, yrmo))
    out[k] <- f
  }
  out
}

#' Render the placeholder thumbnail ("none", for the ends of the record).
render_placeholders <- function(product, root = ".") {
  if (!("thumb" %in% cache_kinds(product))) return(character(0))
  f <- cache_file(product, "thumb", "none", root)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  sz <- panel_size(product, "thumb"); st <- product$style
  render_png(f, sz$w, sz$h, sz$res, {
    par(mar = PANEL_MAR$thumb)
    draw_map(NULL, product$geometry, product$palette, st, main = "", placeholder = "none", cbar = FALSE, cex_main = 0.85 * st$text$cex_main)
  })
  c(none = f)
}

#' Render the series of one metric and return its geometry (the normalized device coordinates of the
#' first and last month's centers and of the plot region, the number of months): the app positions the
#' month line over the image from them.
render_series <- function(product, metric, root = ".") {
  f <- series_file(product, metric, root)
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  sz <- panel_size(product, "series"); st <- product$style
  geom <- NULL
  render_png(f, sz$w, sz$h, sz$res, {
    par(mar = PANEL_MAR$series)
    geom <- draw_series(product$summary, product$months, st, metric = metric, viewer_months = product$viewer_months, at = NULL)
  })
  c(geom, list(metric = metric, file = basename(f), w = sz$w, h = sz$h, first = product$viewer_months[1], last = product$viewer_months[length(product$viewer_months)]))
}

#' The cache manifest (NULL when none).
read_cache_manifest <- function(product, root = ".") {
  f <- file.path(cache_dir(product, root), "manifest.csv")
  if (!file.exists(f)) return(NULL)
  utils::read.csv(f, colClasses = c(kind = "character", yrmo = "character", year = "integer", file = "character", bytes = "numeric", digest = "character"), stringsAsFactors = FALSE)
}

#' The path of a panel relative to the cache folder: <kind>/<yrmo>.png (series: series_<metric>.png).
cache_rel <- function(kind, yrmo) if (identical(kind, "series")) sprintf("series_%s.png", yrmo) else file.path(kind, paste0(yrmo, ".png"))

#' One manifest row per file: kind, yrmo, year, file (relative to the cache folder), bytes, digest.
manifest_rows <- function(kind, yrmo, year, digest, dir) {
  if (length(yrmo) == 0) return(NULL)
  rel <- vapply(yrmo, function(m) cache_rel(kind, m), character(1), USE.NAMES = FALSE)
  data.frame(kind = kind, yrmo = yrmo, year = year, file = rel, bytes = file.info(file.path(dir, rel))$size, digest = digest, stringsAsFactors = FALSE)
}

#' Pre-render a product: the placeholders, the series per metric, the panels of every viewer month of
#' every year whose digest changed (or every year with --force). Writes manifest.csv and cache_info.json.
#' @param months  render these months only (a check or a test); the manifest keeps the other rows.
#' @return invisibly the report written to cache_info.json.
prerender_product <- function(product, root = ".", force = FALSE, prune = FALSE, months = NULL, quiet = FALSE) {
  t_all <- Sys.time()
  dir <- cache_dir(product, root)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  say <- function(...) if (!quiet) cat(sprintf(...), "\n", sep = "")
  kinds <- cache_kinds(product)
  renderer <- if (requireNamespace("ragg", quietly = TRUE)) "ragg" else "cairo"
  digests <- year_digests(product)
  old <- read_cache_manifest(product, root)
  if (prune) {
    others <- list.dirs(dirname(dir), recursive = FALSE, full.names = TRUE)
    keep <- unique(c(basename(dir), vapply(product$variants, function(v) basename(v$cache), character(1))))   # every palette's folder stays
    others <- others[!(basename(others) %in% keep)]
    for (d in others) { say("pruning %s", d); unlink(d, recursive = TRUE) }
  }
  # the placeholders and the series: cheap, always rebuilt
  t0 <- Sys.time()
  ph <- render_placeholders(product, root)
  geoms <- list()
  series_files <- character(0)
  if (!is.null(product$style$series) && "series" %in% product$panels && !is_alt_palette(product)) {
    for (metric in names(product$style$series$metrics)) {
      geoms[[metric]] <- render_series(product, metric, root)
      series_files[metric] <- series_file(product, metric, root)
    }
    write_json_lf(geoms, file.path(dir, "series_geometry.json"))
  }
  if ("main" %in% kinds) write_json_lf(measure_map_geometry(product), file.path(dir, "map_geometry.json"))   # the plot region and the count box, measured where the PNGs are drawn
  t_fixed <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  # the months: by year, where the digest changed or a file is missing
  vm <- product$viewer_months
  if (!is.null(months)) vm <- vm[vm %in% months]
  years <- sort(unique(as.integer(substr(vm, 1, 4))))
  done <- list(); n_rendered <- 0L; n_skipped <- 0L; t_months <- 0
  for (y in years) {
    m <- vm[substr(vm, 1, 4) == as.character(y)]
    rel <- unlist(lapply(kinds, function(k) vapply(m, cache_rel, character(1), kind = k, USE.NAMES = FALSE)))
    o <- if (is.null(old)) old else old[match(rel, old$file), ]
    fresh <- !force && !is.null(o) && !anyNA(o$file) && all(o$digest == digests[[as.character(y)]]) && all(file.exists(file.path(dir, rel)))
    if (fresh) { n_skipped <- n_skipped + length(m); next }
    t0 <- Sys.time()
    for (mm in m) render_month(product, mm, kinds, root)
    dt <- as.numeric(difftime(Sys.time(), t0, units = "secs")); t_months <- t_months + dt
    n_rendered <- n_rendered + length(m)
    say("%d: %d months, %.1f s (%.0f ms per month)", y, length(m), dt, 1000 * dt / length(m))
    done[[as.character(y)]] <- m
  }
  # the manifest: the rows written now replace the old rows of the same files; the rest are kept while their files exist
  rows <- list(manifest_rows("thumb", if (length(ph)) "none" else character(0), NA_integer_, "", dir),
               manifest_rows("series", names(series_files), NA_integer_, "", dir))
  for (y in names(done)) for (k in kinds) rows <- c(rows, list(manifest_rows(k, done[[y]], as.integer(y), digests[[y]], dir)))
  new <- do.call(rbind, rows)
  if (!is.null(old)) {
    keep <- old[!(old$file %in% new$file), ]
    keep <- keep[file.exists(file.path(dir, keep$file)), ]
    new <- rbind(keep, new)
  }
  new <- new[order(new$kind, new$yrmo), ]
  rownames(new) <- NULL
  utils::write.csv(new, file.path(dir, "manifest.csv"), row.names = FALSE)
  by_kind <- lapply(split(new$bytes, new$kind), function(b) list(n = length(b), mean_kb = round(mean(b) / 1024, 1), total_mb = round(sum(b) / 1024^2, 2)))
  info <- list(product = product$id, bundle_id = product$bundle_id, key = product$key, plot_version = PLOT_VERSION, renderer = renderer,
               sizes = product$style$sizes[c(kinds, if (length(series_files)) "series")],
               built_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), r_version = R.version.string,
               viewer_months = length(product$viewer_months), first = product$viewer_months[1], last = product$viewer_months[length(product$viewer_months)],
               kinds = kinds, metrics = names(series_files), n_rendered = n_rendered, n_skipped = n_skipped, force = force,
               seconds = list(total = round(as.numeric(difftime(Sys.time(), t_all, units = "secs")), 1), fixed = round(t_fixed, 1), months = round(t_months, 1),
                              per_month_ms = if (n_rendered) round(1000 * t_months / n_rendered) else NA),
               files = nrow(new), total_mb = round(sum(new$bytes) / 1024^2, 2), by_kind = by_kind, year_digests = as.list(digests))
  write_json_lf(info, file.path(dir, "cache_info.json"))
  say("%s: %d files, %.1f MB; %d months rendered, %d up to date; %.1f s", dir, nrow(new), info$total_mb, n_rendered, n_skipped, info$seconds$total)
  invisible(info)
}

#' At app start: the fixed images (the placeholder, the series and its geometry, the map region) and the
#' manifest exist, else they are rendered now (about a second); the month panels are left to
#' scripts/prerender.R or to the lazy path, so a start never waits for a full prerender. Returns TRUE
#' when something was rendered.
ensure_cache <- function(product, root = ".", quiet = TRUE) {
  dir <- cache_dir(product, root)
  need <- c(file.path(dir, "manifest.csv"), file.path(dir, "cache_info.json"),
            if ("thumb" %in% cache_kinds(product)) cache_file(product, "thumb", "none", root),
            if ("main" %in% cache_kinds(product)) file.path(dir, "map_geometry.json"),
            if (!is.null(product$style$series) && "series" %in% product$panels && !is_alt_palette(product)) file.path(dir, "series_geometry.json"))
  if (all(file.exists(need))) return(FALSE)
  prerender_product(product, root, months = character(0), quiet = quiet)
  TRUE
}

#' The panel files of a month, rendered now when missing (the lazy path; never fails the app for a PNG).
cache_month_files <- function(product, yrmo, kinds = cache_kinds(product), root = ".") {
  files <- cache_file(product, kinds, yrmo, root); names(files) <- kinds
  miss <- kinds[!file.exists(files)]
  if (length(miss) && yrmo %in% product$viewer_months) render_month(product, yrmo, miss, root)
  files
}

#' The series geometry written by the prerender (NULL when none).
read_series_geometry <- function(product, root = ".") {
  f <- file.path(cache_dir(product, root), "series_geometry.json")
  if (!file.exists(f)) return(NULL)
  jsonlite::fromJSON(f, simplifyVector = FALSE)
}
