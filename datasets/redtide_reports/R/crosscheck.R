# The cross-check against the FWC sample database: for every county clause of an FWC report, the
# highest concentration category among the FWC samples taken in that county in the week before the
# report, and for every month the samples' highest category beside the month's. The samples come
# from a local copy of the FWC HAB database (the RedTideMaps clone's cell_counts file, named in
# config.local.R or the environment variable REDTIDE_SAMPLES_CSV), else from FWC's ArcGIS layers.
# The database has no county field: each sample is placed in a county by point-in-polygon against
# the Census cartographic county boundaries (sf), offshore points to the nearest county within 40 km.

COUNTY_SHP_URL <- "https://www2.census.gov/geo/tiger/GENZ2023/shp/cb_2023_us_county_500k.zip"
HAB_LAYERS <- c("https://gis.myfwc.com/mapping/rest/services/Open_Data/Historic_Harmful_Algal_Bloom_Events_1980___1989/MapServer/3",
                "https://gis.myfwc.com/mapping/rest/services/Open_Data/Historic_Harmful_Algal_Bloom_Events_1990___1999/MapServer/4",
                "https://gis.myfwc.com/mapping/rest/services/Open_Data/Historic_Harmful_Algal_Bloom_Events_2000___2006/MapServer/5",
                "https://gis.myfwc.com/mapping/rest/services/Open_Data/Historic_Harmful_Algal_Bloom_Events_2007___2014/MapServer/6",
                "https://gis.myfwc.com/mapping/rest/services/Open_Data/Historic_Harmful_Algal_Bloom_Events_2015___2023/MapServer/12",
                "https://gis.myfwc.com/mapping/rest/services/Open_Data/Recent_Harmful_Algal_Bloom__HAB__Events_2024_present/MapServer/7")

#' FWC's category of a cell count (cells/L).
count_category <- function(n) {
  n <- suppressWarnings(as.numeric(n))
  out <- rep(NA_character_, length(n))
  out[!is.na(n) & n <= 0] <- "not_detected"
  out[!is.na(n) & n > 0 & n <= 1000] <- "background"
  out[!is.na(n) & n > 1000 & n <= 10000] <- "very_low"
  out[!is.na(n) & n > 10000 & n <= 100000] <- "low"
  out[!is.na(n) & n > 100000 & n <= 1e6] <- "medium"
  out[!is.na(n) & n > 1e6] <- "high"
  out
}

#' The path of a local FWC sample CSV, from config.local.R or the environment; NULL when none.
local_samples_csv <- function() {
  p <- Sys.getenv("REDTIDE_SAMPLES_CSV", "")
  if (!nzchar(p) && file.exists("config.local.R")) { e <- new.env(); sys.source("config.local.R", envir = e); p <- get0("samples_csv", envir = e, ifnotfound = "") }
  if (nzchar(p) && file.exists(p)) p else NULL
}

#' The FWC samples: date, lon, lat, count (K. brevis only).
read_samples <- function(hoard = "hoard") {
  p <- local_samples_csv()
  if (!is.null(p)) {
    s <- utils::read.csv(p, stringsAsFactors = FALSE)
    s <- s[grepl("Karenia brevis", s$NAME, ignore.case = TRUE) | is.na(s$NAME), ]
    return(data.frame(date = as.Date(substr(s$SAMPLE_DATE, 1, 10)), lon = as.numeric(s$LONGITUDE), lat = as.numeric(s$LATITUDE), count = as.numeric(s$COUNT_), stringsAsFactors = FALSE))
  }
  message("  no local sample file: pulling the FWC HAB layers (slow)")
  rows <- list()
  for (layer in HAB_LAYERS) {
    offset <- 0L
    repeat {
      url <- sprintf("%s/query?where=1%%3D1&outFields=SAMPLE_DATE,LATITUDE,LONGITUDE,COUNT_,NAME&outSR=4326&f=json&resultOffset=%d&resultRecordCount=2000", layer, offset)
      r <- polite_get(url, hoard, ext = "json")
      if (is.na(r$status) || r$status != 200L) break
      j <- jsonlite::fromJSON(read_text_utf8(r$file))
      f <- j$features$attributes
      if (is.null(f) || !nrow(f)) break
      rows[[length(rows) + 1]] <- f
      if (nrow(f) < 2000) break
      offset <- offset + 2000L
    }
  }
  s <- do.call(rbind, rows)
  s <- s[grepl("Karenia brevis", s$NAME, ignore.case = TRUE), ]
  data.frame(date = as.Date(as.POSIXct(s$SAMPLE_DATE / 1000, origin = "1970-01-01", tz = "UTC")), lon = as.numeric(s$LONGITUDE), lat = as.numeric(s$LATITUDE), count = as.numeric(s$COUNT_), stringsAsFactors = FALSE)
}

#' Florida's counties as an sf object (NAME, geometry), from the Census cartographic boundaries.
florida_counties <- function(hoard = "hoard") {
  r <- polite_get(COUNTY_SHP_URL, hoard, ext = "zip")
  if (is.na(r$status) || r$status != 200L) stop("The county boundaries could not be fetched", call. = FALSE)
  dir <- file.path(hoard, "counties")
  if (!dir.exists(dir)) utils::unzip(r$file, exdir = dir)
  shp <- list.files(dir, pattern = "\\.shp$", full.names = TRUE)[1]
  fl <- sf::st_read(shp, quiet = TRUE)
  fl <- fl[fl$STATEFP == "12", c("NAME", "geometry")]
  fl$NAME <- as.character(fl$NAME)
  fl$NAME[fl$NAME == "Saint Johns"] <- "St. Johns"; fl$NAME[fl$NAME == "Saint Lucie"] <- "St. Lucie"; fl$NAME[fl$NAME == "DeSoto"] <- "DeSoto"
  sf::st_transform(fl, 3086)   # Florida GDL Albers, meters
}

#' Each sample's county: inside a county polygon, else the nearest within max_km (offshore).
assign_counties <- function(samples, counties_sf, max_km = 40) {
  ok <- !is.na(samples$lon) & !is.na(samples$lat)
  pts <- sf::st_as_sf(samples[ok, ], coords = c("lon", "lat"), crs = 4326)
  pts <- sf::st_transform(pts, sf::st_crs(counties_sf))
  inside <- sf::st_join(pts, counties_sf, join = sf::st_within, left = TRUE)
  county <- inside$NAME
  qual <- ifelse(is.na(county), NA_character_, "inshore_or_alongshore")
  miss <- which(is.na(county))
  if (length(miss)) {
    near <- sf::st_nearest_feature(pts[miss, ], counties_sf)
    d <- as.numeric(sf::st_distance(pts[miss, ], counties_sf[near, ], by_element = TRUE)) / 1000
    within <- d <= max_km
    county[miss[within]] <- counties_sf$NAME[near[within]]
    qual[miss[within]] <- "offshore"
  }
  out <- samples
  out$county <- NA_character_; out$qualifier <- NA_character_
  out$county[ok] <- county; out$qualifier[ok] <- qual
  out
}

#' Agreement of two categories: exact, within_one, disagree.
agreement <- function(a, b) {
  ifelse(is.na(a) | is.na(b), "no_samples", ifelse(a == b, "exact", ifelse(abs(CATEGORY_RANK[a] - CATEGORY_RANK[b]) == 1, "within_one", "disagree")))
}

#' Run the cross-check and write checks/crosscheck_*.csv and checks/fig_crosscheck.png.
run_crosscheck <- function(reports, counties, hoard = "hoard", window_days = 7) {
  say <- function(...) message("  ", sprintf(...))
  s <- read_samples(hoard)
  say("samples: %s rows, %s to %s", format(nrow(s), big.mark = ","), min(s$date, na.rm = TRUE), max(s$date, na.rm = TRUE))
  fl <- florida_counties(hoard)
  s <- assign_counties(s, fl)
  say("samples in a county: %s; offshore within 40 km: %s; unplaced: %s", format(sum(s$qualifier %in% "inshore_or_alongshore"), big.mark = ","), format(sum(s$qualifier %in% "offshore"), big.mark = ","), format(sum(is.na(s$county)), big.mark = ","))
  s$category <- count_category(s$count)
  s$county <- norm_county(s$county)
  fwc <- reports[reports$publisher == "FWC-FWRI", ]
  cc <- counties[counties$report_id %in% fwc$report_id, ]
  cc$report_date <- fwc$report_date[match(cc$report_id, fwc$report_id)]
  cc$era <- fwc$era[match(cc$report_id, fwc$report_id)]
  # per county clause: the samples' maximum in the window
  key <- paste(s$county, format(s$date))
  res <- lapply(seq_len(nrow(cc)), function(i) {
    d <- as.Date(cc$report_date[i])
    w <- s[!is.na(s$county) & s$county == cc$county[i] & !is.na(s$date) & s$date >= d - window_days & s$date <= d, ]
    data.frame(samples_n = nrow(w), samples_max = if (nrow(w)) max_category(w$category) else NA_character_, samples_max_count = if (nrow(w)) max(w$count, na.rm = TRUE) else NA_real_, stringsAsFactors = FALSE)
  })
  res <- do.call(rbind, res)
  out <- cbind(cc[, c("report_id", "report_date", "era", "region", "county", "cat_min", "cat_max", "n_samples")], res)
  out$agreement <- agreement(out$cat_max, out$samples_max)
  out$agreement[out$samples_n == 0] <- "no_samples"
  write_csv_lf(out, "checks/crosscheck_counties.csv")
  summ <- as.data.frame.matrix(table(out$era, out$agreement))
  summ <- cbind(era = rownames(summ), n = rowSums(summ), summ)
  rownames(summ) <- NULL
  with_s <- out[out$agreement != "no_samples", ]
  summ$pct_exact_of_sampled <- round(100 * vapply(summ$era, function(e) mean(with_s$agreement[with_s$era == e] == "exact"), numeric(1)))
  summ$pct_within_one_of_sampled <- round(100 * vapply(summ$era, function(e) mean(with_s$agreement[with_s$era == e] %in% c("exact", "within_one")), numeric(1)))
  write_csv_lf(summ, "checks/crosscheck_summary.csv")
  print(summ, row.names = FALSE)
  # per month: the samples' maximum statewide against the month's
  months <- read_csv_chr("data/months.csv")
  s$yrmo <- format(s$date, "%Y%m")
  smax <- tapply(s$category, s$yrmo, max_category)
  mm <- months[months$coverage_tier %in% c("A", "B"), c("yrmo", "max_category", "coverage_tier", "n_reports")]
  mm$samples_max <- unname(smax[mm$yrmo])
  mm$agreement <- agreement(mm$max_category, mm$samples_max)
  write_csv_lf(mm, "checks/crosscheck_months.csv")
  say("months with FWC reports: %d; the samples' statewide maximum equals the month's in %d, within one class in %d more, disagrees in %d",
      nrow(mm), sum(mm$agreement == "exact"), sum(mm$agreement == "within_one"), sum(mm$agreement == "disagree"))
  # the figure
  open_png("checks/fig_crosscheck.png", width = 2000, height = 1000, res = 180)
  on.exit(dev.off())
  layout(matrix(1:2, 1), widths = c(1.1, 1))
  par(mar = c(4, 4.5, 3, 1), cex = 0.9)
  lev <- c("exact", "within_one", "disagree", "no_samples")
  m <- sapply(lev, function(l) tapply(out$agreement == l, out$era, sum))
  m <- t(m[order(rownames(m)), , drop = FALSE])
  barplot(m, col = c("#2a7f3f", "#9fd08c", "#c0392b", "gray80"), border = NA, las = 1, ylab = "county clauses", main = "County clause vs the FWC samples of the week before", legend.text = lev, args.legend = list(bty = "n", x = "topleft"))
  tab <- table(month = factor(mm$max_category, levels = CATEGORIES), samples = factor(mm$samples_max, levels = CATEGORIES))
  image(seq_along(CATEGORIES), seq_along(CATEGORIES), log1p(unclass(tab)), axes = FALSE, xlab = "the month's maximum (reports)", ylab = "the samples' maximum (database)", main = "Months with FWC reports", col = hcl.colors(20, "Blues", rev = TRUE))
  axis(1, seq_along(CATEGORIES), gsub("_", " ", CATEGORIES), cex.axis = 0.75); axis(2, seq_along(CATEGORIES), gsub("_", " ", CATEGORIES), cex.axis = 0.75, las = 1)
  for (i in seq_along(CATEGORIES)) for (j in seq_along(CATEGORIES)) if (tab[i, j] > 0) text(i, j, tab[i, j], cex = 0.8)
  box(col = "gray60")
  invisible(list(counties = out, summary = summ, months = mm))
}
