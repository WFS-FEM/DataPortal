# The region of a data download (issue #3): the part of the grid that the tables and the grids of a
# download cover. A region is first what the user gave (region_domain(), the whole domain;
# region_box(), a bounding box by its coordinates; region_cells(), a drawn region, a set of grid
# cells that a lasso or a brush of the Data Export page made, or a file on the command line) and is
# then resolved against a product: region_resolve() is the one place that judges a region and turns
# it into cells. The selection is the data cells among the region's cells (grid.csv$domain): land
# and the water without data (the Atlantic-side box) are in no table. The window of a region is the
# smallest rectangle of whole cells around it, the frame of its grids.
# Not to be confused with map_region() (R/cache.R), the plot region of the map image.

#' The whole domain: every cell of the grid and every sample of the bundle.
region_domain <- function() structure(list(type = "domain"), class = "region")

#' A region from what a caller holds: a region as it is, NULL as the whole domain, one string in the
#' form of the command line (region_parse()).
as_region <- function(x) {
  if (inherits(x, "region")) return(x)
  if (is.null(x)) return(region_domain())
  if (is.character(x) && length(x) == 1) return(region_parse(x))
  stop("Not a region: ", paste(class(x), collapse = " "), call. = FALSE)
}

#' A bounding box by its four edges in decimal degrees (west of Greenwich negative). Nothing is
#' judged here: region_resolve() refuses a box that cannot be used, with its reason. A cell belongs
#' to the box when its center is inside, the four edges included; a sample by its own longitude and
#' latitude, compared as the bundle stores them.
region_box <- function(west, east, south, north) {
  num <- function(x) { v <- suppressWarnings(as.numeric(x)); if (length(v) == 1) v else NA_real_ }
  structure(list(type = "box", west = num(west), east = num(east), south = num(south), north = num(north)), class = "region")
}

#' A drawn region: a set of grid cells, whatever made it (the lasso or the brush of the Data Export
#' page, a file on the command line). A cell belongs to it when it is listed; a sample when the grid
#' cell it falls in is listed, so a coastal station comes with its cell, which the grid treats as
#' land and which has no map value. Nothing is judged here: region_resolve() refuses a list that
#' cannot be used, with its reason. The cells are kept in ascending order, each once; `hash` is the
#' first eight characters of the md5 of that list, the region's mark in the names of a download.
#' @param cells   cell numbers.
#' @param problem why what was given is not a list of cells (region_mask()), or NULL.
#' @param source  the file the list came from (the command line), or NULL.
region_cells <- function(cells, problem = NULL, source = NULL) {
  v <- suppressWarnings(as.numeric(unlist(cells, use.names = FALSE)))
  v <- sort(unique(v), na.last = TRUE)
  structure(list(type = "cells", cells = v, hash = cells_hash(v), problem = problem, source = source), class = "region")
}

#' The first eight characters of the md5 of a list of cells written as "12,13,40" (the bytes of
#' that text, with no line end): the same list has the same mark on every machine.
cells_hash <- function(cells) {
  f <- tempfile("cells_"); on.exit(unlink(f))
  writeBin(charToRaw(paste(fmt_num(cells), collapse = ",")), f)
  substr(unname(tools::md5sum(f)), 1, 8)
}

#' A drawn region from the form the Data Export page holds it in: one character per grid cell in
#' cell order, "1" for a cell of the region and "0" for the others (www/draw.js writes it at the
#' end of every stroke). Text of another length or with another character is not a list of this
#' grid's cells: the region carries that as its problem, and region_resolve() refuses it.
#' @param n the number of cells of the grid.
region_mask <- function(mask, n) {
  mask <- if (is.character(mask) && length(mask) == 1 && !is.na(mask)) mask else ""
  if (!nzchar(mask)) return(region_cells(integer(0)))
  if (nchar(mask) != n || grepl("[^01]", mask)) return(region_cells(integer(0), problem = sprintf("The drawn region is not a list of this grid's %s cells: draw it again", fmt_n(n))))
  region_cells(which(strsplit(mask, "", fixed = TRUE)[[1]] == "1"))
}

#' The cells of a region file: a CSV file with a column `cell` (the region file or the grid table
#' of a download), or a file of cell numbers without a header, separated by commas, spaces or
#' line ends.
read_cells_file <- function(file) {
  if (!file.exists(file)) stop("No such file of cells: ", file, call. = FALSE)
  first <- readLines(file, n = 1, warn = FALSE)
  if (length(first) && grepl("[A-Za-z]", first)) {
    d <- utils::read.csv(file, stringsAsFactors = FALSE, check.names = FALSE)
    if (!"cell" %in% names(d)) stop("The file of cells has no column named cell: ", basename(file), call. = FALSE)
    return(d$cell)
  }
  x <- unlist(strsplit(readLines(file, warn = FALSE), "[,;[:space:]]+"))
  suppressWarnings(as.numeric(x[nzchar(x)]))
}

#' A region from its form on the command line: "domain", "box:<west>,<east>,<south>,<north>", or
#' "cells:<file>", a file of cell numbers (read_cells_file()).
region_parse <- function(text) {
  if (identical(text, "domain")) return(region_domain())
  if (length(text) == 1 && grepl("^box:", text)) {
    p <- strsplit(sub("^box:", "", text), ",", fixed = TRUE)[[1]]
    if (length(p) != 4) stop("A box is written box:<west>,<east>,<south>,<north>, as in box:-83.5,-82,26.5,28", call. = FALSE)
    return(region_box(p[1], p[2], p[3], p[4]))
  }
  if (length(text) == 1 && grepl("^cells:", text)) {
    file <- sub("^cells:", "", text)
    return(region_cells(read_cells_file(file), source = basename(file)))
  }
  stop("Unknown region: ", paste(text, collapse = " "), " (available: domain, box:<west>,<east>,<south>,<north>, cells:<file>)", call. = FALSE)
}

#' The form of a region on the command line, read back by region_parse(). A drawn region is named
#' by a file: the one it came from, or the region file of its download.
region_arg <- function(region) switch(region$type, domain = "domain",
  box = sprintf("box:%s", paste(fmt_num(c(region$west, region$east, region$south, region$north)), collapse = ",")),
  cells = sprintf("cells:%s", if (is.null(region$source)) "<file>" else region$source),
  stop("Unknown region type: ", region$type, call. = FALSE))

#' A longitude or a latitude in words: "83.5W", "82W", "26.5N".
degrees_text <- function(x, axis = c("lon", "lat")) {
  axis <- match.arg(axis)
  paste0(fmt_num(abs(x)), if (axis == "lon") ifelse(x < 0, "W", "E") else ifelse(x < 0, "S", "N"))
}

#' The mark of a region in the names of a download: nothing for the whole domain, so those names
#' stay plain (as the default palette leaves the names of the figures unmarked); the edges of a box
#' ("box_83.5W-82W_26.5N-28N"); for a drawn region the first eight characters of the md5 of its list
#' of cells ("cells_1a2b3c4d"), so two different regions share a name only if those eight characters
#' coincide (one chance in 4.3 billion for a pair); the region file inside a download lists the cells.
region_tag <- function(region) switch(region$type, domain = "",
  box = sprintf("box_%s-%s_%s-%s", degrees_text(region$west), degrees_text(region$east), degrees_text(region$south, "lat"), degrees_text(region$north, "lat")),
  cells = sprintf("cells_%s", region$hash),
  stop("Unknown region type: ", region$type, call. = FALSE))

#' Why a box cannot be used on a grid, or NULL: a missing or impossible coordinate, edges in the
#' wrong order, a box that misses the grid (with a hint where the signs or the order of the
#' coordinates look mistaken).
box_refusal <- function(region, product) {
  b <- c(west = region$west, east = region$east, south = region$south, north = region$north)
  ext <- as.numeric(product$grid$extent)
  grid <- sprintf("longitude %s to %s, latitude %s to %s", fmt_num(ext[1]), fmt_num(ext[2]), fmt_num(ext[3]), fmt_num(ext[4]))
  if (anyNA(b)) return(sprintf("The box needs four numbers, west, east, south and north: %s missing or not a number", paste(names(b)[is.na(b)], collapse = ", ")))
  if (any(abs(b[1:2]) > 180)) return("A longitude lies between -180 and 180")
  if (any(abs(b[3:4]) > 90)) return(sprintf("A latitude lies between -90 and 90%s", if (all(abs(b[1:2]) <= 90)) ": are the longitudes and the latitudes swapped?" else ""))
  minus <- if (ext[2] < 0 && any(b[1:2] > 0)) sprintf(": longitudes west of Greenwich are negative (the grid runs from %s to %s)", fmt_num(ext[1]), fmt_num(ext[2])) else ""   # a longitude typed without its minus sign
  if (b[["west"]] >= b[["east"]]) return(sprintf("The west edge (%s) must be west of the east edge (%s)%s", fmt_num(b[["west"]]), fmt_num(b[["east"]]), if (nzchar(minus)) minus else if (all(b[1:2] < 0)) ": of two negative longitudes the west one is the larger number without its sign" else ""))
  if (b[["south"]] >= b[["north"]]) return(sprintf("The south edge (%s) must be south of the north edge (%s)", fmt_num(b[["south"]]), fmt_num(b[["north"]])))
  if (b[["east"]] < ext[1] || b[["west"]] > ext[2] || b[["north"]] < ext[3] || b[["south"]] > ext[4]) {
    swapped <- !(b[["north"]] < ext[1] || b[["south"]] > ext[2] || b[["east"]] < ext[3] || b[["west"]] > ext[4])   # the latitudes given as longitudes
    return(sprintf("The box lies outside the grid (%s)%s", grid, if (swapped) ": are the longitudes and the latitudes swapped?" else minus))
  }
  NULL
}

#' The window of a set of cells: the smallest rectangle of whole cells around them.
#' @param inside cell numbers (at least one).
#' @return list(col0, col1, row0, row1, ncols, nrows, extent, cells): the first and last column and
#'   row, the shape, the extent c(xmin, xmax, ymin, ymax) on cell edges, and the cells of the
#'   rectangle in file order (row by row from its northwest corner). The edges come from the grid's
#'   extent, never from the `cellsize` string of the header (SCHEMA.md 3.6): the multiplication comes
#'   before the division, so an edge such as -83.5 is exact.
region_window <- function(inside, product) {
  g <- product$grid; C <- product$cells
  ext <- as.numeric(g$extent)
  cols <- range(C$col[inside]); rows <- range(C$row[inside])
  x <- function(k) ext[1] + (k * (ext[2] - ext[1])) / g$ncols   # the edge east of k columns
  y <- function(k) ext[4] - (k * (ext[4] - ext[3])) / g$nrows   # the edge south of k rows
  list(col0 = cols[1], col1 = cols[2], row0 = rows[1], row1 = rows[2], ncols = cols[2] - cols[1] + 1L, nrows = rows[2] - rows[1] + 1L,
       extent = c(x(cols[1] - 1), x(cols[2]), y(rows[2]), y(rows[1] - 1)),
       cells = as.vector(outer(cols[1]:cols[2], (rows[1]:rows[2] - 1L) * g$ncols, "+")))
}

#' Resolve a region against a product: judge it and name its cells. It never stops on what a user
#' gave: a region that cannot be used comes back with ok = FALSE and the reason in `message`.
#' @param region a region, or what as_region() takes.
#' @return list(ok, message, region, inside, cells, n_cells, km2, n_land, n_nodata, window, notes):
#'   `inside` every grid cell of the region in cell order; `cells` the data cells among them, the
#'   selection, with their count and their area; the land cells and the water cells without data
#'   among `inside`; the window (region_window()); sentences for the page and the README.
region_resolve <- function(region, product) {
  region <- as_region(region)
  C <- product$cells
  if (!identical(as.integer(C$cell), seq_len(nrow(C)))) stop("grid.csv does not list the cells in cell order", call. = FALSE)
  refused <- function(msg) structure(list(ok = FALSE, message = msg, region = region, inside = integer(0), cells = integer(0), n_cells = 0L, km2 = 0,
                                          n_land = 0L, n_nodata = 0L, window = NULL, notes = character(0)), class = "region_resolved")
  notes <- character(0)
  if (identical(region$type, "box")) {
    no <- box_refusal(region, product)
    if (!is.null(no)) return(refused(no))
    ext <- as.numeric(product$grid$extent)
    if (region$west < ext[1] || region$east > ext[2] || region$south < ext[3] || region$north > ext[4])
      notes <- sprintf("The box reaches beyond the grid (longitude %s to %s, latitude %s to %s) and ends at its edge.", fmt_num(ext[1]), fmt_num(ext[2]), fmt_num(ext[3]), fmt_num(ext[4]))
    if (ext[2] < 0 && region$east > 0)   # an east edge typed without its minus sign still gives a box, a wider one than meant: say so
      notes <- c(notes, sprintf("The east edge (%s) lies east of Greenwich: longitudes west of Greenwich are negative.", fmt_num(region$east)))
  }
  if (identical(region$type, "cells")) {   # a drawn region: a list of this grid's cells
    if (!is.null(region$problem)) return(refused(region$problem))
    v <- region$cells
    if (!length(v)) return(refused(if (is.null(region$source)) "The drawn region holds no cell yet: outline or shade it on the map"   # the page: nothing drawn so far
                                   else sprintf("The file of cells lists no cell: %s", region$source)))                            # the command line: an empty file
    wrong <- is.na(v) | v != round(v) | v < 1 | v > nrow(C)
    if (any(wrong)) return(refused(sprintf("The drawn region lists %s not a cell of this grid (the cells are the whole numbers from 1 to %s)", if (sum(wrong) == 1) "1 entry that is" else sprintf("%s entries that are", fmt_n(sum(wrong))), fmt_n(nrow(C)))))
  }
  inside <- switch(region$type,
    domain = seq_len(nrow(C)),
    box = which(C$lon >= region$west & C$lon <= region$east & C$lat >= region$south & C$lat <= region$north),
    cells = as.integer(region$cells),
    stop("Unknown region type: ", region$type, call. = FALSE))
  if (identical(region$type, "box") && !length(inside)) {   # a box between the centers: say where the nearest one is
    k <- which.min((C$lon - (region$west + region$east) / 2)^2 + (C$lat - (region$south + region$north) / 2)^2)
    return(refused(sprintf("The box holds no cell center: a cell belongs to a box when its center is inside (the nearest center is at longitude %s, latitude %s)", fmt_num(C$lon[k]), fmt_num(C$lat[k]))))
  }
  cells <- inside[C$domain[inside]]
  if (region$type %in% c("box", "cells") && !length(cells))
    return(refused(sprintf("The %s holds no grid cell with data: its %s on land or on water without data", if (identical(region$type, "box")) "box" else "drawn region",
                           if (length(inside) == 1) "cell lies" else sprintf("%s cells lie", fmt_n(length(inside))))))
  if (identical(region$type, "cells") && length(cells) < length(inside))   # the cells listed that carry no data: in no table, but their samples are the region's
    notes <- c(notes, sprintf("%s of its %s on land or on water without data: no map value there; the samples taken in %s are included.",
                              fmt_n(length(inside) - length(cells)), if (length(inside) - length(cells) == 1) "cells lies" else "cells lie", if (length(inside) - length(cells) == 1) "it" else "them"))
  out <- list(ok = TRUE, message = "", region = region, inside = inside, cells = cells, n_cells = length(cells), km2 = sum(C$km2[cells]),
              n_land = sum(!C$water[inside]), n_nodata = sum(C$water[inside] & !C$domain[inside]),
              window = if (length(inside)) region_window(inside, product) else NULL, notes = notes)
  if (!length(cells)) { out$ok <- FALSE; out$message <- "The region holds no grid cell with data" }
  structure(out, class = "region_resolved")
}

#' Does a resolved region hold these points? The region's own rule, on the coordinates given: the
#' whole domain holds every point. The check of a download asks it of every row it wrote.
#' @param lon,lat the points; cell their grid cells (for a region that is a set of cells).
region_holds <- function(rr, lon, lat, cell = NULL) switch(rr$region$type,
  domain = rep(TRUE, length(lon)),
  box = { b <- rr$region; lon >= b$west & lon <= b$east & lat >= b$south & lat <= b$north },   # the edges included, no tolerance
  cells = !is.na(cell) & cell %in% rr$inside,                                                    # a point by its grid cell: listed or not (a point off the grid is in no cell)
  stop("Unknown region type: ", rr$region$type, call. = FALSE))

#' The rows of product$samples in a resolved region for the months given, in the bundle's order.
#' The whole domain takes every row of those months, the coastal stations (in cells the grid treats
#' as land) and the few just outside the grid included, so its counts are the bundle's.
region_samples <- function(rr, product, months) {
  S <- product$samples
  if (is.null(S)) return(integer(0))
  which(S$yrmo %in% months & region_holds(rr, S$lon, S$lat, S$cell))
}

#' The samples of the months given that a box leaves out by a rounding step: outside the box by their
#' positions as stored, and inside it once it is widened by `tol` degrees on every side (half a unit
#' of the sixth decimal, the precision the positions are given in: a position stored as
#' 28.000000000000004 is such a sample for a north edge at 28). The README of a download counts
#' them, so that a reader who filters at six decimals finds the difference explained. 0 for a
#' region that is not a box.
region_near_samples <- function(rr, product, months, tol = 5e-7) {
  S <- product$samples
  if (is.null(S) || !identical(rr$region$type, "box")) return(0L)
  b <- rr$region
  wide <- S$lon >= b$west - tol & S$lon <= b$east + tol & S$lat >= b$south - tol & S$lat <= b$north + tol
  sum(S$yrmo %in% months & wide & !region_holds(rr, S$lon, S$lat, S$cell))
}

#' A resolved region in a few words, for the line that says what a download holds: "the whole domain".
region_label <- function(rr) switch(rr$region$type, domain = "the whole domain",
  box = { b <- rr$region; sprintf("the box %s to %s, %s to %s", degrees_text(b$west), degrees_text(b$east), degrees_text(b$south, "lat"), degrees_text(b$north, "lat")) },
  cells = sprintf("the drawn region of %s cell%s", fmt_n(length(rr$inside)), if (length(rr$inside) == 1) "" else "s"),
  stop("Unknown region type: ", rr$region$type, call. = FALSE))

#' A resolved region as its README states it: what was given and the rule that makes a cell and a
#' sample part of it, one sentence each.
region_given <- function(rr) switch(rr$region$type,
  domain = c("As given: the whole domain.", "The rule: every grid cell with data is included, and every sample of the bundle in these months."),
  box = { b <- rr$region
    c(sprintf("As given: a bounding box, west %s, east %s, south %s, north %s (decimal degrees; west of Greenwich is negative).", fmt_num(b$west), fmt_num(b$east), fmt_num(b$south), fmt_num(b$north)),
      "The rule: a grid cell is included when its center lies in the box, the four edges included; a sample is included when its own longitude and latitude lie in the box, compared as the bundle stores them, so a sample may lie in the box while the center of its cell does not.") },
  cells = c(sprintf("As given: a drawn region, a list of %s grid cell%s%s; the region file of the download lists them, and %s in the names of the files marks this list.", fmt_n(length(rr$inside)),
                    if (length(rr$inside) == 1) "" else "s", if (is.null(rr$region$source)) "" else sprintf(" read from %s", rr$region$source), region_tag(rr$region)),
            "The rule: a grid cell is included when it is listed; a sample is included when the grid cell it falls in is listed, so the samples of a coastal station come with its cell, which the grid treats as land."),
  stop("Unknown region type: ", rr$region$type, call. = FALSE))
