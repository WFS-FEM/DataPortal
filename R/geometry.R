# The grid geometry the plot functions draw on: the matrix shape image() wants, the cell-center axes,
# the plot limits and aspect, and the land and no-data bitmaps, all from the bundle's grid and cells.

#' A cell-order vector as the z matrix of image(): first index west to east, second south to north.
to_z <- function(v, ncols, nrows) matrix(v, nrow = ncols)[, nrows:1]

#' The geometry of a bundle's grid.
#' @param grid  meta$grid of the bundle (ncols, nrows, extent, cellsize).
#' @param cells the grid.csv table (lon, lat, water, domain).
#' @param style the style list (map$asp_lat for the aspect ratio).
map_geometry <- function(grid, cells, style) {
  ncols <- grid$ncols; nrows <- grid$nrows
  if (nrow(cells) != ncols * nrows) stop("grid.csv has ", nrow(cells), " rows, the grid ", ncols * nrows, " cells", call. = FALSE)
  ext <- as.numeric(grid$extent)
  xs <- sort(unique(cells$lon)); ys <- sort(unique(cells$lat))
  asp_lat <- if (is.null(style$map$asp_lat)) mean(ext[3:4]) else style$map$asp_lat
  list(ncols = ncols, nrows = nrows, xs = xs, ys = ys,
       xlim = ext[1:2], ylim = ext[3:4], asp = 1 / cos(asp_lat * pi / 180), cellsize = grid$cellsize,
       land_z = to_z(ifelse(!cells$water, 1, NA), ncols, nrows),
       nodata_z = to_z(ifelse(cells$water & !cells$domain, 1, NA), ncols, nrows))
}
