# The measurements of issue #15, step 1: what the GIF animation costs with each encoder (gifski,
# magick), each frame source, each frame size and each way to carry the provenance, so that Holden
# can decide them (the plan's G1 to G8). Run from the repository root:
#   Rscript docs/issue15_gif-animation/measure_gif.R
# It writes, beside this file:
#   gif_measurements.csv       one row per frame set and encoder: seconds, peak memory, file size, what the GIF holds
#   gif_measurements_env.csv   the machine and the package versions of the run
#   inset_cover.csv            what the inset's box hides of the map, at several sizes, over the record
#   hoard/ (gitignored)        the frames (hoard/frames/<set>/), the animations (hoard/gif/), single frames to look at (hoard/look/)
# Every stage runs in a fresh Rscript process, so its peak memory is its own (ps::ps_memory_info(),
# the peak working set: R and the native code of the encoder). The frames of a set are written once
# as PNG files and each encoder runs on the same files, so the time to make the frames and the time
# to encode them are separate columns. A stage that runs longer than TIMEOUT_S is stopped and its row
# says so. The script reads cache/ (the "cached" frame sources) and writes nothing there.
# Needs gifski, magick, ps, png and ragg; about seven minutes.
# The table in this folder is the run of 23 Nov 2026 at commit 3ea34a5. The variants it measures and
# Holden decided against at checkpoint M (the inset in the corner, the strip under every frame, the
# inset over the animation's months) were then removed from R/plot_export.R, so the script runs at
# that commit and stops with this explanation at later ones.
.root <- local({
  if (file.exists("WFS-Portal.Rproj")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), "..", ".."), winslash = "/"))
  stop("Run from the repository root", call. = FALSE)
})
here <- file.path(.root, "docs", "issue15_gif-animation")
hoard <- file.path(here, "hoard")
args <- commandArgs(TRUE)
opt <- function(name, default = NULL) { i <- which(args == name); if (length(i) && i[1] < length(args)) args[i[1] + 1] else default }

# Before anything is written: the variants the measurements compare must be in the code.
local({
  code <- new.env(); sys.source(file.path(.root, "R", "plot_export.R"), envir = code)
  if (!("place" %in% names(formals(code$draw_gif_frame))))
    stop("These measurements ran at commit 3ea34a5; the variants they compare were removed from R/plot_export.R after checkpoint M. Check out that commit to run them again.", call. = FALSE)
})

FPS <- 5          # frames a second in every animation measured (the app's default play speed)
HOLD_S <- 3       # the seconds the closing frame is held
TIMEOUT_S <- 300  # a stage is stopped after this long

# The frame sets. source: "drawn" (every frame drawn at its size with the inset, draw_gif_frame()),
# "cached_inset" (the cached main panel read back, scaled, the inset drawn over it), "cached" (the
# cached main panels as they are, no inset: the baseline of the issue's first measurement).
# provenance: "credits" (a closing frame), "strip" (the footer under every frame), "none".
sets <- data.frame(stringsAsFactors = FALSE,
  source     = c("drawn", "drawn", "drawn", "drawn", "drawn", "drawn", "drawn", "drawn", "drawn", "cached_inset", "cached_inset", "cached", "cached"),
  width      = c(800,     800,     800,     1200,    600,     800,     800,     800,     800,     800,            800,            800,      800),
  palette    = c("rainbow", "rainbow", "rainbow", "rainbow", "rainbow", "red", "red", "rainbow", "rainbow", "rainbow", "rainbow", "rainbow", "rainbow"),
  n          = c(12,      120,     502,     120,     120,     12,      120,     12,      120,     120,            502,            120,      502),
  provenance = c("credits", "credits", "credits", "credits", "credits", "credits", "credits", "strip", "strip", "credits", "credits", "none", "none"))
sets$id <- with(sets, sprintf("%s_%d_%s_%d_%s", source, width, palette, n, provenance))
# gifski runs on every set; magick where the frames are drawn in the rainbow with a closing frame; magick with its frame optimization at 800 px
encoders_of <- function(s) {
  main <- s$source == "drawn" && s$palette == "rainbow" && s$provenance == "credits"
  c("gifski", if (main) "magick", if (main && s$width == 800) "magick_opt")
}

# ---- helpers ----
mb <- function(bytes) round(bytes / 1024^2)
secs_since <- function(t0) as.numeric(difftime(Sys.time(), t0, units = "secs"))
write_csv_lf <- function(df, file) { con <- file(file, open = "wb"); on.exit(close(con)); utils::write.csv(df, con, row.names = FALSE, eol = "\n", na = "") }

#' The pixel size of a PNG from its header: c(width, height).
png_size <- function(file) {
  b <- as.integer(readBin(file, "raw", 24))
  c(sum(b[17:20] * 256^(3:0)), sum(b[21:24] * 256^(3:0)))
}

#' What a GIF file holds, read block by block: the signature, the pixel size, the frames, the delay of
#' each frame in hundredths of a second, the loop count (0: forever; NA: plays once).
gif_info <- function(file) {
  b <- readBin(file, "raw", file.info(file)$size)
  v <- function(i) as.integer(b[i]); u16 <- function(i) v(i) + 256L * v(i + 1L)
  table_bytes <- function(packed) if (bitwAnd(packed, 128L) > 0) 3L * 2L^(bitwAnd(packed, 7L) + 1L) else 0L
  skip_sub <- function(i) { while (v(i) != 0L) i <- i + v(i) + 1L; i + 1L }   # past a chain of data sub-blocks
  i <- 14L + table_bytes(v(11L))
  delays <- integer(0); pending <- NA_integer_; loop <- NA_integer_
  repeat {
    id <- v(i)
    if (id == 0x3B) break
    if (id == 0x21 && v(i + 1L) == 0xF9) { pending <- u16(i + 4L); i <- i + 8L }                     # the graphic control of the next frame
    else if (id == 0x21 && v(i + 1L) == 0xFF) {                                                       # an application block: the loop count
      if (identical(rawToChar(b[(i + 3L):(i + 13L)]), "NETSCAPE2.0") && v(i + 14L) == 3L) loop <- u16(i + 16L)
      i <- skip_sub(i + 14L)
    } else if (id == 0x21) i <- skip_sub(i + 2L)
    else if (id == 0x2C) { delays <- c(delays, pending); pending <- NA_integer_; i <- skip_sub(i + 11L + table_bytes(v(i + 9L))) }   # an image
    else stop("Not a GIF block at byte ", i, " of ", file, call. = FALSE)
  }
  list(signature = rawToChar(b[1:6]), width = u16(7L), height = u16(9L), frames = length(delays), delays = delays, loop = loop)
}
delays_text <- function(d) { r <- rle(d); paste(sprintf("%dx%d", r$lengths, r$values), collapse = " ") }

load_product <- function() {
  for (f in sort(list.files(file.path(.root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
  source(file.path(.root, "config", "products.R"))
  def <- products[["redtide"]]
  make_product(def, read_bundle(file.path(.root, "data", def$bundle)), root = .root)
}
months_of <- function(p, n) {
  vm <- p$viewer_months
  if (n == 12) vm[substr(vm, 1, 4) == "2018"] else if (n >= length(vm)) vm else utils::tail(vm, n)
}
#' The device of a frame `width` pixels wide: the main panel's shape, its resolution scaled with it.
frame_device <- function(p, width) { sz <- p$style$sizes$main; list(w = width, h = round(width * sz$h / sz$w), res = sz$res * width / sz$w) }

# ---- the stages (each in its own process) ----
#' The frames of a set as PNG files under hoard/frames/<id>/, with files.txt (the frames in order) and
#' closing.txt (the closing frame, or empty).
stage_frames <- function(id) {
  s <- sets[sets$id == id, ]
  p <- load_product(); p <- with_palette(p, s$palette)   # the code is sourced before with_palette() is looked up
  loaded <- ps::ps_memory_info()[["wset"]]
  dv <- frame_device(p, s$width); ms <- months_of(p, s$n); g <- p$geometry; st <- p$style
  dir <- file.path(hoard, "frames", id); unlink(dir, recursive = TRUE); dir.create(dir, recursive = TRUE)
  per <- numeric(0); closing <- ""; strip_px <- 0
  t_all <- Sys.time()
  if (s$source == "cached") {
    files <- cache_file(p, "main", ms, .root)
    if (!all(file.exists(files))) stop("The cache lacks main panels: run scripts/prerender.R redtide", call. = FALSE)
  } else {
    footer <- NULL
    if (s$provenance == "strip") {
      footer <- footer_layout(export_footer(p), dv$w / dv$res)
      footer$inches <- round(footer$inches * dv$res) / dv$res; strip_px <- round(footer$inches * dv$res)
    }
    files <- file.path(dir, paste0(ms, ".png"))
    for (i in seq_along(ms)) {
      t0 <- Sys.time(); m <- ms[i]
      if (s$source == "drawn") render_image(files[i], "png", dv$w, dv$h + strip_px, dv$res, draw_gif_frame(p, m, footer = footer))
      else {
        img <- png::readPNG(cache_file(p, "main", m, .root))
        render_image(files[i], "png", dv$w, dv$h, dv$res, {
          par(mar = PANEL_MAR$main, xpd = NA); map_frame(g)
          b <- gif_inset_box(p, map_info_lines(p$summary[p$summary$yrmo == m, ], st))
          rasterImage(img, grconvertX(0, "ndc", "user"), grconvertY(0, "ndc", "user"), grconvertX(1, "ndc", "user"), grconvertY(1, "ndc", "user"), interpolate = TRUE)
          draw_gif_inset(p, m, b$fig)
        })
      }
      per[i] <- secs_since(t0)
    }
    if (s$provenance == "credits") { closing <- file.path(dir, "closing.png"); render_image(closing, "png", dv$w, dv$h, dv$res, draw_gif_credits(p, ms)) }
  }
  out <- list(frames_s = secs_since(t_all), frame_ms = if (length(per) > 1) 1000 * stats::median(per[-1]) else NA_real_,
              frames_peak_mb = mb(ps::ps_memory_info()[["peak_wset"]]), loaded_mb = mb(loaded), months = sprintf("%s-%s", ms[1], ms[length(ms)]),
              frames_mb = round(sum(file.info(files)$size) / 1024^2, 1))
  writeLines(files, file.path(dir, "files.txt")); writeLines(closing, file.path(dir, "closing.txt"))
  out
}

#' One encoder on the frames of a set: hoard/gif/<id>_<encoder>.gif.
stage_encode <- function(id, encoder) {
  s <- sets[sets$id == id, ]
  dir <- file.path(hoard, "frames", id)
  frames <- readLines(file.path(dir, "files.txt")); closing <- readLines(file.path(dir, "closing.txt")); closing <- closing[nzchar(closing)]
  wh <- png_size(frames[1]); W <- s$width; H <- round(W * wh[2] / wh[1])
  out <- file.path(hoard, "gif", sprintf("%s_%s.gif", id, encoder)); dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE); unlink(out)
  t0 <- Sys.time()
  if (identical(encoder, "gifski")) {
    # gifski takes one delay for every frame: the closing frame is held by repeating it
    gifski::gifski(c(frames, rep(closing, round(HOLD_S * FPS))), out, width = W, height = H, delay = 1 / FPS, loop = TRUE, progress = FALSE)
  } else {
    img <- magick::image_read(c(frames, closing))
    if (wh[1] != W) img <- magick::image_resize(img, sprintf("%dx%d!", W, H))
    an <- magick::image_animate(img, delay = c(rep(100 / FPS, length(frames)), if (length(closing)) HOLD_S * 100), loop = 0, optimize = identical(encoder, "magick_opt"))
    magick::image_write(an, out, format = "gif")
  }
  secs <- secs_since(t0)
  g <- gif_info(out)
  list(encode_s = secs, encode_peak_mb = mb(ps::ps_memory_info()[["peak_wset"]]), size_kb = round(file.info(out)$size / 1024),
       gif_width = g$width, gif_height = g$height, gif_frames = g$frames, gif_delays_cs = delays_text(g$delays), gif_loop = g$loop)
}

#' An R process with the code sourced and the product built, nothing drawn: the memory every frames stage starts from.
stage_baseline <- function() { p <- load_product(); list(loaded_mb = mb(ps::ps_memory_info()[["wset"]]), peak_mb = mb(ps::ps_memory_info()[["peak_wset"]]), months = length(p$viewer_months)) }

stage <- opt("--stage")
if (!is.null(stage)) {
  res <- switch(stage, frames = stage_frames(opt("--set")), encode = stage_encode(opt("--set"), opt("--encoder")), baseline = stage_baseline(),
                stop("Unknown stage: ", stage, call. = FALSE))
  saveRDS(res, opt("--result"))
  quit(save = "no", status = 0)
}

# ---- the driver ----
for (pkg in c("gifski", "magick", "ps", "png", "ragg")) if (!requireNamespace(pkg, quietly = TRUE)) stop("The measurements need the package ", pkg, call. = FALSE)
this <- file.path(here, "measure_gif.R")
rscript <- file.path(R.home("bin"), "Rscript")
#' Run a stage in a fresh process; its result, or a note when it failed or was stopped.
#' @param cores confine the process to this many processor cores (Windows: `start /affinity`), or NULL.
run_stage <- function(..., cores = NULL) {
  res <- tempfile("measure_gif_", fileext = ".rds"); on.exit(unlink(res))
  t0 <- Sys.time()
  stage_args <- c(shQuote(this), ..., "--result", shQuote(res))
  status <- suppressWarnings(
    if (is.null(cores)) system2(rscript, stage_args, timeout = TIMEOUT_S)
    else system2("cmd", c("/c", "start", "\"\"", "/b", "/wait", "/affinity", sprintf("%X", 2^cores - 1), shQuote(paste0(rscript, ".exe")), stage_args), timeout = TIMEOUT_S))
  if (file.exists(res)) return(readRDS(res))
  list(note = if (identical(as.integer(status), 124L) || secs_since(t0) >= TIMEOUT_S) sprintf("stopped after %d s", TIMEOUT_S) else sprintf("failed (status %s)", status))
}
dir.create(file.path(hoard, "look"), recursive = TRUE, showWarnings = FALSE)
t_run <- Sys.time()

# the machine and the versions
mem <- ps::ps_system_memory()
env <- c(date = format(Sys.time(), "%Y-%m-%d %H:%M"), r = R.version.string, platform = R.version$platform, cores = parallel::detectCores(),
         ram_gb = round(mem$total / 1024^3, 1), ram_available_gb = round(mem$avail / 1024^3, 1),
         gifski = as.character(utils::packageVersion("gifski")), magick = as.character(utils::packageVersion("magick")),
         imagemagick = as.character(magick::magick_config()$version), ragg = as.character(utils::packageVersion("ragg")),
         png = as.character(utils::packageVersion("png")), fps = FPS, hold_s = HOLD_S, timeout_s = TIMEOUT_S)
write_csv_lf(data.frame(key = names(env), value = unname(env)), file.path(here, "gif_measurements_env.csv"))

# single frames to look at, and what the inset hides (in this process: nothing here is timed)
p <- load_product(); red <- with_palette(p, "red")
dv <- frame_device(p, 800)
look <- function(name, expr, h = dv$h) render_image(file.path(hoard, "look", name), "png", dv$w, h, dv$res, expr)
y2018 <- months_of(p, 12)
look("frame_201809_above.png", draw_gif_frame(p, "201809"))
look("frame_201809_corner.png", draw_gif_frame(p, "201809", place = "corner"))
look("frame_201809_above_months.png", draw_gif_frame(p, "201809", months = y2018))
look("frame_201809_above_red.png", draw_gif_frame(red, "201809"))
look("frame_199503_above.png", draw_gif_frame(p, "199503"))
look("frame_200510_above.png", draw_gif_frame(p, "200510"))
ft <- footer_layout(export_footer(p), dv$w / dv$res); ft$inches <- round(ft$inches * dv$res) / dv$res
look("frame_201809_strip.png", draw_gif_frame(p, "201809", footer = ft), h = dv$h + round(ft$inches * dv$res))
look("closing_2018.png", draw_gif_credits(p, y2018))
look("closing_2018_red.png", draw_gif_credits(red, y2018))

V <- p$values[, p$viewer_months]; cells <- p$cells
cover_row <- function(what, place, w, h, u) {
  on <- cells$domain & cells$lon >= u[1] & cells$lon <= u[2] & cells$lat >= u[3] & cells$lat <= u[4]
  pos <- colSums(V[on, , drop = FALSE] > 0, na.rm = TRUE)
  data.frame(box = what, place = place, width_frac = w, height_frac = h, lon_west = round(u[1], 2), lon_east = round(u[2], 2), lat_south = round(u[3], 2), lat_north = round(u[4], 2),
             domain_cells = sum(on), months_with_positive = sum(pos > 0), months = ncol(V), max_value = if (any(on)) round(max(V[on, ], na.rm = TRUE)) else 0)
}
cover <- list(); tmp <- tempfile(fileext = ".png"); inset0 <- GIF_INSET
for (place in c("above", "corner")) for (wh in list(c(0.40, 0.22), c(0.46, 0.26), c(0.52, 0.28), c(0.58, 0.30))) {
  GIF_INSET$w <- wh[1]; GIF_INSET$h <- wh[2]; b <- NULL
  render_image(tmp, "png", dv$w, dv$h, dv$res, b <- draw_gif_frame(p, "201809", place = place))
  cover[[length(cover) + 1]] <- cover_row("inset", place, wh[1], wh[2], b$usr)
}
GIF_INSET <- inset0
bx <- NULL   # the count box at its widest (September 2018, the largest exposure), for comparison
render_image(tmp, "png", dv$w, dv$h, dv$res, { par(mar = PANEL_MAR$main); map_frame(p$geometry)
  bx <- legend(p$style$map$info$position, legend = map_info_lines(p$summary[p$summary$yrmo == "201809", ], p$style), cex = p$style$text$cex_info,
               inset = p$style$map$info$inset, x.intersp = 0.3, y.intersp = 0.9, plot = FALSE)$rect })
usr_w <- diff(range(p$geometry$xlim)); usr_h <- diff(range(p$geometry$ylim))
cover[[length(cover) + 1]] <- cover_row("count box (Sep 2018)", "", round(bx$w / usr_w, 2), round(bx$h / usr_h, 2), c(bx$left, bx$left + bx$w, bx$top - bx$h, bx$top))
unlink(tmp)
write_csv_lf(do.call(rbind, cover), file.path(here, "inset_cover.csv"))
cat("inset_cover.csv written\n")

# the stages
base <- run_stage("--stage", "baseline")
cat(sprintf("baseline: the product loaded, %s MB\n", base$loaded_mb))
cols <- c("set", "source", "palette", "months", "n_months", "width", "provenance", "frames_s", "frame_ms", "frames_mb", "frames_peak_mb", "encoder", "encode_s", "encode_peak_mb",
          "size_kb", "gif_width", "gif_height", "gif_frames", "gif_delays_cs", "gif_loop", "colors_png", "colors_gif", "diff_mean", "diff_max", "note")
rows <- list()
add_row <- function(s, fr, encoder, en) {
  r <- as.list(stats::setNames(rep(NA, length(cols)), cols))
  r$set <- s$id; r$source <- s$source; r$palette <- s$palette; r$n_months <- s$n; r$width <- s$width; r$provenance <- s$provenance
  r$months <- if (is.null(fr$months)) NA else fr$months
  for (k in c("frames_s", "frame_ms", "frames_mb", "frames_peak_mb")) if (!is.null(fr[[k]])) r[[k]] <- fr[[k]]
  r$encoder <- encoder
  for (k in intersect(names(en), cols)) r[[k]] <- en[[k]]
  if (!is.null(fr$note)) r$note <- paste("frames:", fr$note)
  rows[[length(rows) + 1]] <<- as.data.frame(r, stringsAsFactors = FALSE)
  out <- do.call(rbind, rows)
  for (k in c("frames_s", "encode_s")) out[[k]] <- round(as.numeric(out[[k]]), 2)
  out$frame_ms <- round(as.numeric(out$frame_ms))
  write_csv_lf(out, file.path(here, "gif_measurements.csv"))   # after every row, so a stopped run keeps what it measured
}
#' How a frame survives the 256 colors of a GIF: the frame of September 2018 read back from the
#' animation (with magick) beside its PNG: the distinct colors of each, the mean and the largest
#' difference of a channel (0 to 255). The frame read back is kept under hoard/look/.
quality <- function(id, encoder, gif) {
  src <- file.path(hoard, "frames", id, "201809.png")
  if (!file.exists(src) || !file.exists(gif)) return(list())
  back <- file.path(hoard, "look", sprintf("back_201809_%s_%s.png", id, encoder))
  k <- match(src, readLines(file.path(hoard, "frames", id, "files.txt")))
  tryCatch({
    magick::image_write(magick::image_read(gif)[k], back, format = "png")
    a <- png::readPNG(src)[, , 1:3]; b <- png::readPNG(back)[, , 1:3]
    code <- function(x) length(unique(as.vector(round(x[, , 1] * 255) * 65536 + round(x[, , 2] * 255) * 256 + round(x[, , 3] * 255))))
    d <- abs(a - b) * 255
    list(colors_png = code(a), colors_gif = code(b), diff_mean = round(mean(d), 2), diff_max = round(max(d)))
  }, error = function(e) { cat("  the frame could not be compared:", conditionMessage(e), "\n"); list() })
}
frames_of <- list()
for (i in seq_len(nrow(sets))) {
  s <- sets[i, ]
  fr <- run_stage("--stage", "frames", "--set", s$id)
  frames_of[[s$id]] <- fr
  cat(sprintf("%-36s frames: %s\n", s$id, if (is.null(fr$note)) sprintf("%.1f s, peak %s MB", fr$frames_s, fr$frames_peak_mb) else fr$note))
  for (encoder in encoders_of(s)) {
    en <- if (is.null(fr$note)) run_stage("--stage", "encode", "--set", s$id, "--encoder", encoder) else list()
    if (is.null(en$note) && length(en) && s$n == 12) en <- c(en, quality(s$id, encoder, file.path(hoard, "gif", sprintf("%s_%s.gif", s$id, encoder))))
    cat(sprintf("%-36s %-10s %s\n", s$id, encoder, if (!length(en)) "not run" else if (!is.null(en$note)) en$note else sprintf("%.1f s, peak %s MB, %s KB, %s frames (%s)", en$encode_s, en$encode_peak_mb, format(en$size_kb, big.mark = ","), en$gif_frames, en$gif_delays_cs)))
    add_row(s, fr, encoder, en)
  }
}
# gifski works on every core of the machine; the host of issue #10 has two. The whole record again,
# the encoder confined to two cores (Windows only: the affinity of the process).
if (identical(.Platform$OS.type, "windows")) {
  s <- sets[sets$id == "drawn_800_rainbow_502_credits", ]; fr <- frames_of[[s$id]]
  en <- if (is.null(fr$note)) run_stage("--stage", "encode", "--set", s$id, "--encoder", "gifski", cores = 2) else list()
  cat(sprintf("%-36s %-10s %s\n", s$id, "gifski, 2 cores", if (!length(en)) "not run" else if (!is.null(en$note)) en$note else sprintf("%.1f s, peak %s MB", en$encode_s, en$encode_peak_mb)))
  add_row(s, fr, "gifski, 2 cores", en)
}
cat(sprintf("gif_measurements.csv written: %d rows, %.0f s\n", length(rows), secs_since(t_run)))
