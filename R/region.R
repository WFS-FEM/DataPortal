# The region of a data download (issue #3): the part of the grid that the tables and the grids of a
# download cover. A region is first what the user gave (region_domain(), the whole domain; a box by
# its coordinates and a set of cells join it with the region tools of the Data page) and is then
# resolved against a product: region_resolve() is the one place that judges a region and turns it
# into cells. The selection is the data cells among the region's cells (grid.csv$domain): land and
# the water without data (the Atlantic-side box) are in no table. The window of a region is the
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

#' A region from its form on the command line: "domain".
region_parse <- function(text) {
  if (identical(text, "domain")) return(region_domain())
  stop("Unknown region: ", paste(text, collapse = " "), " (available: domain)", call. = FALSE)
}

#' The form of a region on the command line, read back by region_parse().
region_arg <- function(region) switch(region$type, domain = "domain", stop("Unknown region type: ", region$type, call. = FALSE))

#' The mark of a region in the names of a download: nothing for the whole domain, so those names
#' stay plain (as the default palette leaves the names of the figures unmarked).
region_tag <- function(region) switch(region$type, domain = "", stop("Unknown region type: ", region$type, call. = FALSE))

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
  inside <- switch(region$type,
    domain = seq_len(nrow(C)),
    stop("Unknown region type: ", region$type, call. = FALSE))
  cells <- inside[C$domain[inside]]
  out <- list(ok = TRUE, message = "", region = region, inside = inside, cells = cells, n_cells = length(cells), km2 = sum(C$km2[cells]),
              n_land = sum(!C$water[inside]), n_nodata = sum(C$water[inside] & !C$domain[inside]),
              window = if (length(inside)) region_window(inside, product) else NULL, notes = character(0))
  if (!length(cells)) { out$ok <- FALSE; out$message <- "The region holds no grid cell with data" }
  structure(out, class = "region_resolved")
}

#' Does a resolved region hold these points? The region's own rule, on the coordinates given: the
#' whole domain holds every point. The check of a download asks it of every row it wrote.
#' @param lon,lat the points; cell their grid cells (for a region that is a set of cells).
region_holds <- function(rr, lon, lat, cell = NULL) switch(rr$region$type,
  domain = rep(TRUE, length(lon)),
  stop("Unknown region type: ", rr$region$type, call. = FALSE))

#' The rows of product$samples in a resolved region for the months given, in the bundle's order.
#' The whole domain takes every row of those months, the coastal stations (in cells the grid treats
#' as land) and the few just outside the grid included, so its counts are the bundle's.
region_samples <- function(rr, product, months) {
  S <- product$samples
  if (is.null(S)) return(integer(0))
  which(S$yrmo %in% months & region_holds(rr, S$lon, S$lat, S$cell))
}

#' A resolved region in a few words, for the line that says what a download holds: "the whole domain".
region_label <- function(rr) switch(rr$region$type, domain = "the whole domain", stop("Unknown region type: ", rr$region$type, call. = FALSE))

#' A resolved region as its README states it: what was given and the rule that makes a cell and a
#' sample part of it, one sentence each.
region_given <- function(rr) switch(rr$region$type,
  domain = c("As given: the whole domain.", "The rule: every grid cell with data is included, and every sample of the bundle in these months."),
  stop("Unknown region type: ", rr$region$type, call. = FALSE))
