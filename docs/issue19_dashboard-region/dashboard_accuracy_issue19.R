# Does the Dashboard say of a region what the region's download says? (Issue #19, step 6: the plan's
# second condition, for every month of the record and several regions.)
# For each region the script makes the download from the command line, as a user would
# (scripts/export.R redtide data all --region ...), and reads its files in base R. It then runs the
# Dashboard itself for the same region: the app's own server code (the product's module on
# shiny::testServer, the real product, the region set through the inputs the browser sets), stepped
# through all the months, and keeps what the page is sent, as text: the lines of the count box on
# the map, the lines of the key information and the hover tips of the series for each metric. The
# same lines are built here from the download's monthly table, with no function of the portal, and
# the two are compared as text. The three panels that are pictures (the class histogram, the value
# histogram, the samples panel) are compared by what they are drawn from: the numbers and the rows
# the Dashboard hands to the plot functions, against the download's tables.
# The regions: the test box (Tampa Bay to Charlotte Harbor, longitude -83.5 to -82, latitude 26.5 to
# 28); a drawn region of the grid cells of that box, land cells among them; a drawn region with a
# ragged edge and a part of its own offshore; and four boxes that divide the grid between them,
# whose sum is set against the whole domain's own count box.
#   1. the count box on the map                         (8 lines x months x regions)
#   2. the key information                              (8 lines x months x regions)
#   3. the hover tips of the series                     (4 metrics x months x regions)
#   4. the class histogram and the samples panel's legend: the counts they are drawn from
#   5. the samples panel: the samples drawn, row for row (the first three regions)
#   6. the value histogram: the cell values binned       (the first three regions)
#   7. the four boxes summed, against the whole domain's count box, the text of the cached maps
# It prints, check by check, how many texts or numbers were compared and how many differ, and ends
# with an error if any does. With --tamper three numbers of the test box's table are changed after
# it is read (one month's exposure and its maximum, another month's count of a class), to show that
# the comparisons notice: checks 1 to 4 must then fail for the test box.
# Run from the repository root: Rscript docs/issue19_dashboard-region/dashboard_accuracy_issue19.R [--tamper]
args <- commandArgs(TRUE); tamper <- "--tamper" %in% args
t_start <- Sys.time()
failed <- 0L
say <- function(ok, what, ...) { cat(sprintf("%s %s\n", if (isTRUE(ok)) "ok  " else "FAIL", sprintf(what, ...))); if (!isTRUE(ok)) failed <<- failed + 1L; invisible(ok) }
n <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
num <- function(x) vapply(x, function(v) format(v, big.mark = ",", scientific = FALSE, trim = TRUE), "")   # each number on its own: format() of a vector gives them a common form
differ <- function(a, b, tol = 0) {
  if (length(a) != length(b)) return(max(length(a), length(b)))
  if (is.character(a) || is.character(b)) return(sum(is.na(a) != is.na(b) | (!is.na(a) & !is.na(b) & a != b)))
  sum(is.na(a) != is.na(b) | (!is.na(a) & !is.na(b) & abs(a - b) > tol * pmax(1, abs(b))))
}
work <- file.path(tempdir(), "dashboard_accuracy"); unlink(work, recursive = TRUE); dir.create(work, recursive = TRUE)

# ---- the downloads, read in base R ----
download <- function(name, region, items) {
  out <- file.path(work, name); dir.create(out, recursive = TRUE)
  log <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("scripts/export.R", "redtide", "data", "all", "--region", region, "--items", items, "--out", shQuote(out)), stdout = TRUE, stderr = TRUE))
  z <- list.files(out, pattern = "[.]zip$", full.names = TRUE)
  if (length(z) != 1) stop("The download failed: ", paste(log, collapse = "\n"), call. = FALSE)
  utils::unzip(z, exdir = out)
  cat(sprintf("     download: scripts/export.R redtide data all --region %s --items %s -> %s, %s bytes\n", sub(work, "<work>", region, fixed = TRUE), items, basename(z), n(file.size(z))))
  out
}
one <- function(dir, pattern) { f <- list.files(dir, pattern = pattern, full.names = TRUE); stopifnot(length(f) == 1); f }
csv <- function(f) utils::read.csv(f, colClasses = c(year_month = "character"), stringsAsFactors = FALSE)

# ---- the lines of the page, built from a download's monthly table (no function of the portal) ----
short <- function(v) {   # 950, 12.3k, 310.5M: as the key information prints a maximum
  a <- abs(v)
  if (a < 1e3) return(format(round(v), scientific = FALSE))
  u <- if (a < 1e6) list(1e3, "k") else if (a < 1e9) list(1e6, "M") else list(1e9, "B")
  paste0(sub("[.]0$", "", formatC(v / u[[1]], digits = 1, format = "f")), u[[2]])
}
CLASSES <- c(n_le1k = "<= 1k", n_1k_10k = "1k to 10k", n_10k_100k = "10k to 100k", n_100k_1M = "100k to 1M", n_gt1M = "> 1M")
count_box <- function(t, head) cbind(head, sprintf("exposure %s cells/L", num(signif(t$exposure, 3))), sprintf("%s positives", num(t$n_pos)),
                                     vapply(names(CLASSES), function(k) sprintf("%s %s", num(t[[k]]), CLASSES[[k]]), character(nrow(t))))
key_info <- function(t, label) {
  area <- function(k, name) sprintf("Area > %s: %s km2 (%s cells)", name, num(round(t[[paste0("km2_ge", k)]])), num(t[[paste0("n_ge", k)]]))
  rank <- vapply(t$exposure, function(x) sum(t$exposure > x) + 1, 0)
  cbind(sprintf("Region: %s grid cell%s in %s, %s km2", num(t$n_cells), ifelse(t$n_cells == 1, "", "s"), label, num(round(t$km2_cells))),
        ifelse(t$max_cells > 0, sprintf("Maximum cell: %s cells/L", vapply(t$max_cells, short, "")), "Maximum cell: none (the region is zero everywhere)"),
        area("10k", "10k"), area("100k", "100k"), area("1M", "1M"),
        ifelse(t$exposure > 0, sprintf("Exposure rank: %s of %s months, in the region", num(rank), num(nrow(t))), "Exposure rank: NA"))
}
tips <- function(t) list(exposure = sprintf("%s | %s cells/L", t$year_month, num(signif(t$exposure, 3))), n_ge10k = sprintf("%s | %s grid cells", t$year_month, num(round(t$n_ge10k))),
                         km2_ge10k = sprintf("%s | %s km2", t$year_month, num(round(t$km2_ge10k))), n_gt1M = sprintf("%s | %s grid cells", t$year_month, num(round(t$n_gt1M))))
deg <- function(x, minus, plus) paste0(sprintf("%.15g", abs(x)), if (x < 0) minus else plus)
box_label <- function(b) sprintf("the box %s to %s, %s to %s", deg(b[1], "W", "E"), deg(b[2], "W", "E"), deg(b[3], "S", "N"), deg(b[4], "S", "N"))

# ---- the Dashboard: the app's own code, the region set as the browser sets it ----
for (f in sort(list.files("R", pattern = "[.]R$", full.names = TRUE))) source(f)
env <- new.env(); sys.source("config/products.R", envir = env)
p <- make_product(env$products$redtide, read_bundle(file.path("data", env$products$redtide$bundle), verify = FALSE), root = ".")
months <- p$viewer_months; grid <- p$cells
text_of <- function(html) {   # the lines of the key information as a reader sees them
  x <- regmatches(html, gregexpr("(?s)<div class=\"info-line\">.*?</div>", html, perl = TRUE))[[1]]
  x <- gsub("<[^>]+>", " ", x); x <- gsub("&gt;", ">", x, fixed = TRUE); x <- gsub("&lt;", "<", x, fixed = TRUE); x <- gsub("&amp;", "&", x, fixed = TRUE)
  trimws(gsub("\\s+", " ", x))
}
dashboard <- function(inputs) {
  .inputs <- inputs; .months <- months; .text_of <- text_of; .got <- NULL
  month <- list(yrmo = shiny::reactiveVal(.months[length(.months)]), index = shiny::reactiveVal(length(.months)))
  shiny::testServer(mod_product_server, args = list(id = "redtide", product = p, month = month, site = list(preload_all = FALSE), jump = shiny::reactiveVal(NULL), root = ".",
                                                   nav = shiny::reactiveVal("redtide"), playing = shiny::reactiveVal(TRUE)), {   # the play "on": the three pictures are not drawn here
    session$flushReact()
    do.call(session$setInputs, .inputs); session$flushReact()
    .msg <- function(k) session$userData$panel_msgs[[paste0("redtide-", k)]]
    .tips <- list()
    for (.k in c("n_ge10k", "km2_ge10k", "n_gt1M", "exposure")) { session$setInputs(`series-metric` = .k); session$flushReact(); .tips[[.k]] <- as.character(.msg("series-wrap")$tips) }
    .count <- .info <- vector("list", length(.months))
    for (.i in seq_along(.months)) {
      month$yrmo(.months[.i]); session$flushReact(); session$elapse(150); session$flushReact()
      .count[[.i]] <- as.character(.msg("map-count")$lines); .info[[.i]] <- .text_of(output[["info-box"]]$html)
    }
    .got <<- list(count = .count, info = .info, tips = .tips, view = view(), series = .msg("series-wrap")$alt)
  })
  .got
}
mask <- function(cells) paste(as.integer(seq_len(nrow(grid)) %in% cells), collapse = "")
cells_file <- function(name, cells) { f <- file.path(work, paste0("cells_", gsub("[^a-z0-9]+", "_", tolower(name)), ".csv")); writeLines(c("cell", cells), f); f }

# ---- the regions ----
box <- c(-83.5, -82, 26.5, 28)
in_box <- grid$cell[grid$lon >= box[1] & grid$lon <= box[2] & grid$lat >= box[3] & grid$lat <= box[4]]                     # every cell of the box, land among them
ragged <- grid$cell[(grid$lon + 82.9)^2 + (grid$lat - 27.5)^2 < 0.6^2 | (grid$lon >= -85.2 & grid$lon <= -84.9 & grid$lat >= 26.9 & grid$lat <= 27.2)]   # a disk on the coast and a patch offshore
x0 <- -84.123456; y0 <- 27.654321; ext <- as.numeric(p$grid$extent)   # no cell center and no sample lies on these two lines (issue #3's four boxes)
stopifnot(!any(grid$lon == x0 | grid$lat == y0))
quads <- list(c(ext[1], x0, ext[3], y0), c(x0, ext[2], ext[3], y0), c(ext[1], x0, y0, ext[4]), c(x0, ext[2], y0, ext[4]))
box_region <- function(name, b, items = "monthly") list(name = name, cli = sprintf("box:%s", paste(sprintf("%.15g", b), collapse = ",")), items = items, head = "In the box", label = box_label(b),
                                                        inputs = list(`region-region` = "box", `region-west` = b[1], `region-east` = b[2], `region-south` = b[3], `region-north` = b[4]))
drawn_region <- function(name, cells, items = "monthly") list(name = name, cli = sprintf("cells:%s", cells_file(name, cells)), items = items, head = "In the drawn region",
                                                              label = sprintf("the drawn region of %s cells", n(length(cells))), inputs = list(`region-region` = "cells", `region-cells` = mask(cells)))
regions <- c(list(box_region("the test box", box, "monthly,values,samples"), drawn_region("the cells of the test box, drawn", in_box, "monthly,values,samples"),
                  drawn_region("a ragged drawn region", ragged, "monthly,values,samples")),
             lapply(seq_along(quads), function(i) box_region(sprintf("quadrant %d", i), quads[[i]])))
cat(sprintf("The record: %s months, %s to %s; the grid: %s cells, %s with data. Seven regions.\n", n(length(months)), months[1], months[length(months)], n(nrow(grid)), n(sum(grid$domain))))

cat("\nThe whole domain's Dashboard (for the two lines of the key information that stay the whole map's)\n")
whole <- dashboard(list(`region-region` = "domain"))
say(all(lengths(whole$info) == 7) && all(lengths(whole$count) == 0), "with the whole domain the key information has 7 lines in each of the %s months and no count box is sent", n(length(months)))
method <- t(vapply(whole$info, function(x) sub(": ", " (whole map): ", x[1:2], fixed = TRUE), character(2)))

total <- c(count = 0L, info = 0L, tips = 0L)
tables <- list()
for (r in regions) {
  cat(sprintf("\n%s (%s)\n", r$name, r$label))
  dir <- download(gsub("[^a-z0-9]+", "_", tolower(r$name)), r$cli, r$items)
  t <- csv(one(dir, "_monthly_")); stopifnot(identical(sub("-", "", t$year_month, fixed = TRUE), months))
  if (tamper && identical(r$name, "the test box")) { i <- which.max(t$exposure); t$exposure[i] <- t$exposure[i] * 1.01; j <- which.max(t$n_10k_100k); t$n_10k_100k[j] <- t$n_10k_100k[j] + 1L; t$max_cells[i] <- 2 * t$max_cells[i]
    cat(sprintf("     TAMPERED: the exposure of %s raised by 1%% and its maximum doubled, the cells of 10k to 100k in %s raised by one\n", t$year_month[i], t$year_month[j])) }
  t0 <- Sys.time(); d <- dashboard(r$inputs)
  cat(sprintf("     the Dashboard: %s grid cells; the series titled \"%s\"; %s months stepped in %.0f s\n", n(length(d$view$rr$cells)), sub("; click.*$", "", d$series), n(length(months)),
              as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  # 1. the count box
  page <- do.call(rbind, d$count); want <- count_box(t, r$head)
  off <- if (identical(dim(page), dim(want))) sum(page != want) else length(want)
  say(off == 0, "1. the count box on the map: %s lines, %s differing", n(length(want)), n(off)); total[["count"]] <- total[["count"]] + length(want)
  # 2. the key information
  page <- do.call(rbind, d$info); want <- cbind(key_info(t, r$label), method)
  off <- if (identical(dim(page), dim(want))) sum(page != want) else length(want)
  say(off == 0, "2. the key information: %s lines, %s differing", n(length(want)), n(off)); total[["info"]] <- total[["info"]] + length(want)
  if (off > 0 && identical(dim(page), dim(want))) { k <- which(page != want, arr.ind = TRUE)[1, ]; cat(sprintf("     the first: %s, the page \"%s\", the table \"%s\"\n", t$year_month[k[1]], page[k[1], k[2]], want[k[1], k[2]])) }
  # 3. the series
  want <- tips(t)
  off <- sum(vapply(names(want), function(k) differ(d$tips[[k]], want[[k]]), 0))
  say(off == 0, "3. the hover tips of the series, four metrics: %s tips, %s differing", n(4 * nrow(t)), n(off)); total[["tips"]] <- total[["tips"]] + 4 * nrow(t)
  # 4. what the class histogram and the samples panel's legend are drawn from: the row of the view's table
  cols <- c(names(CLASSES), "n_samples", "n_samples_pos", "s_le1k", "s_1k_10k", "s_10k_100k", "s_100k_1M", "s_gt1M")
  off <- sum(vapply(cols, function(k) differ(as.numeric(d$view$table[[k]]), as.numeric(t[[k]])), 0))
  say(off == 0, "4. the counts the class histogram and the samples panel's legend are drawn from: %s numbers, %s differing", n(length(cols) * nrow(t)), n(off))
  if (grepl("samples", r$items)) {
    # 5. the samples the samples panel draws, month by month, against the download's samples
    s <- csv(one(dir, "_samples_")); s$yrmo <- sub("-", "", s$year_month, fixed = TRUE)
    rows <- unlist(d$view$samples[months], use.names = FALSE); drawn <- p$samples[rows, , drop = FALSE]
    same <- nrow(s) == nrow(drawn) && differ(s$yrmo, drawn$yrmo) + differ(s$lon, drawn$lon) + differ(s$lat, drawn$lat) + differ(s$cells, drawn$cells) == 0
    say(same, "5. the samples the samples panel draws: %s rows over the record, the download's samples row for row (the month, the longitude, the latitude, the count)", n(nrow(drawn)))
    # 6. the cell values the value histogram bins, against the download's cell values
    v <- csv(one(dir, "_values_.*[.]csv$")); v <- v[order(v$year_month, v$cell), ]
    cells <- sort(d$view$rr$cells); mine <- as.vector(p$values[cells, months])
    same <- nrow(v) == length(mine) && identical(v$cell, rep(cells, times = length(months))) && differ(v$value, mine) == 0
    say(same, "6. the cell values the value histogram bins: %s values (%s cells x %s months), the download's cell values", n(length(mine)), n(length(cells)), n(length(months)))
  }
  tables[[r$name]] <- t
}

cat("\n7. The four boxes summed, against the whole domain's own count box\n")
Q <- tables[grepl("^quadrant", names(tables))]
say(sum(vapply(Q, function(t) t$n_cells[1], 0)) == sum(grid$domain), "the four boxes hold %s cells between them, every cell with data once", n(sum(vapply(Q, function(t) t$n_cells[1], 0))))
add <- function(k) Reduce(`+`, lapply(Q, function(t) t[[k]]))
U <- p$summary[match(months, p$summary$yrmo), ]
cols <- c("exposure", "n_pos", names(CLASSES))
off <- vapply(cols, function(k) differ(add(k), U[[k]], tol = if (is.double(U[[k]])) 1e-9 else 0), 0)
say(sum(off) == 0, "summed over the four boxes, the exposure, the positives and the five classes equal the numbers of the whole domain's Dashboard in every month (%s numbers)%s", n(length(cols) * length(months)),
    if (sum(off)) paste0("; differing: ", paste(sprintf("%s (%s)", names(off)[off > 0], off[off > 0]), collapse = ", ")) else "")
sums <- as.data.frame(lapply(stats::setNames(cols, cols), add))
printed <- t(vapply(seq_along(months), function(i) map_info_lines(U[i, ], p$style), character(7)))   # the text the pre-render prints into the map of the month
off <- sum(printed != count_box(sums, "x")[, -1])
say(off == 0, "and the seven lines built from those sums are the lines printed in the cached map of each month (%s lines, %s differing)", n(length(printed)), n(off))

unlink(work, recursive = TRUE)
cat(sprintf("\nCompared as text over the seven regions: %s lines of the count box, %s lines of the key information, %s hover tips.\n", n(total[["count"]]), n(total[["info"]]), n(total[["tips"]])))
cat(sprintf("%s (%.0f s)\n", if (failed) sprintf("%s check(s) FAILED", failed) else "Every check passed.", as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
if (failed) quit(status = 1)
