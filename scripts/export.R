# Export figures from the command line (issue #2): what the app's Export dialog downloads, without a
# browser. Run from the repository root:
#   Rscript scripts/export.R <product_id> map|dashboard|pdf|gif <from> [<to>] [--format png|tif|jpg] [--dpi 300] [--fps 5] [--closing] [--palette <name>] [--out <dir>] [--no-limit]
# Months are written as yrmo (201809). One month writes one image; a range writes one zip of the
# images and a README.txt. Every image carries the footer of the product (the makers, the data line, the funding) in
# a strip under the figure. Default output folder: the working directory. --no-limit lifts the
# months-per-download limits of the app (R/export.R: EXPORT_MAX_MONTHS).
# pdf takes years (2018, or 2005 2018) and writes the year pages, twelve maps a page, as one PDF with a
# closing page; it has no limit and ignores --format and --dpi.
# gif takes a first and a last month (201801 201812) and writes the animation (issue #15): a frame a
# month, the map with the exposure series as an inset; --fps 2, 5 or 10 is its speed in frames a
# second, and --closing ends it with a frame of the provenance, held 3 seconds (without it the
# animation starts again at once). It has no limit, ignores --format and --dpi, and needs the gifski
# package.
# --palette names one of the product's palettes (red for the red tide maps; without it the bundle's
# default, the rainbow); a palette other than the default marks the file names (redtide_map_201809_red.png).
#
# The data downloads (issue #3), what the app's Data page downloads:
#   Rscript scripts/export.R <product_id> data <from>|all [<to>] [--region domain|box:<west>,<east>,<south>,<north>|cells:<file>] [--items monthly,values,samples,ascii,netcdf] [--no-zeros] [--out <dir>] [--no-limit]
# data takes a first and a last month (201801 201812), one month, or `all` for the whole record, and
# writes one zip: what --items names (monthly, the monthly table of the region, the default; values,
# every data cell of the region in every month; samples, the samples of the region; ascii, the maps
# as ESRI ASCII grids, one per month; netcdf, the maps as one NetCDF file, which needs the ncdf4
# package), the table of the region's grid cells and a README.txt. --no-zeros lists the cell values
# above zero only. --no-limit lifts the row limit of the cell values (R/export_data.R:
# DATA_MAX_ROWS). Every download is read back and checked against its region before it is zipped.
# --region is the whole domain (the default) or a bounding box by its four edges in decimal degrees,
# west of Greenwich negative: --region box:-83.5,-82,26.5,28 (Tampa Bay to Charlotte Harbor). A grid
# cell belongs to the box when its center is inside, the edges included; a sample by its own
# longitude and latitude. The grids are cropped to the whole cells around the box. A box that cannot
# be used (edges in the wrong order, outside the grid, no cell with data) stops with its reason.
# --region cells:<file> is a drawn region, a list of grid cells: a CSV file with a column `cell`
# (the region file of a download made on the Data Export page with the lasso or the brush, or the
# grid table of any download), or a file of cell numbers. A cell belongs to it when it is listed; a
# sample when the grid cell it falls in is listed. The download carries the list as its region file.
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root", call. = FALSE)
})
usage <- paste("Usage: Rscript scripts/export.R <product_id> map|dashboard|pdf|gif <from> [<to>] [--format png|tif|jpg] [--dpi 300] [--fps 5] [--closing] [--palette <name>] [--out <dir>] [--no-limit]",
               "       Rscript scripts/export.R <product_id> data <from>|all [<to>] [--region domain|box:<west>,<east>,<south>,<north>|cells:<file>] [--items monthly,values,samples,ascii,netcdf] [--no-zeros] [--out <dir>] [--no-limit]", sep = "\n")
args <- commandArgs(TRUE)
valued <- c("--format", "--dpi", "--out", "--palette", "--fps", "--region", "--items")
opt <- function(name, default) { i <- which(args == name); if (length(i) && i[1] < length(args)) args[i[1] + 1] else default }
is_value <- seq_along(args) %in% (which(args %in% valued) + 1)
pos <- args[!grepl("^--", args) & !is_value]
if (length(pos) < 3 || length(pos) > 4) stop(usage, call. = FALSE)
for (f in sort(list.files(file.path(.root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
source(file.path(.root, "config", "products.R"))
def <- products[[pos[1]]]
if (is.null(def)) stop("No product \"", pos[1], "\" in config/products.R", call. = FALSE)
product <- make_product(def, read_bundle(file.path(data_root(.root), "data", def$bundle)), root = .root)
if (identical(pos[2], "data")) {   # the data downloads: the tables of a region
  vm <- product$viewer_months; all <- identical(pos[3], "all")
  limits <- export_limits_data()
  if ("--no-limit" %in% args) limits$max_rows <- Inf
  spec <- export_spec_data(product, from = if (all) vm[1] else pos[3], to = if (all) vm[length(vm)] else if (length(pos) == 4) pos[4] else pos[3],
                           region = region_parse(opt("--region", "domain")), items = strsplit(opt("--items", "monthly"), ",", fixed = TRUE)[[1]],
                           zeros = !("--no-zeros" %in% args), limits = limits)
  run <- export_run_data
} else {
  limits <- export_limits()
  if ("--no-limit" %in% args) limits$max_months[] <- Inf
  spec <- export_spec(product, what = pos[2], format = opt("--format", "png"), from = pos[3], to = if (length(pos) == 4) pos[4] else pos[3],
                      dpi = opt("--dpi", EXPORT_DPI[1]), limits = limits, palette = opt("--palette", NULL), fps = opt("--fps", EXPORT_GIF_FPS[1]), closing = "--closing" %in% args)
  run <- export_run
}
if (!spec$ok) stop(spec$message, call. = FALSE)
out_dir <- opt("--out", getwd())
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
file <- file.path(out_dir, spec$name)
t0 <- Sys.time()
run(product, spec, file, root = .root)
cat(sprintf("%s\n%s  %.1f s  %s KB\n", spec$label, file, as.numeric(difftime(Sys.time(), t0, units = "secs")), format(round(file.info(file)$size / 1024), big.mark = ",")))
