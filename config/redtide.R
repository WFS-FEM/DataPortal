# The default preset: the standalone "Red Tide Maps" application (one product, no product tabs).
site <- list(
  title            = "Red Tide Maps",
  products         = "redtide",
  play_interval_ms = 200,                  # the default auto-play speed
  speeds_ms        = c(500, 200, 100),     # the speed select: slow / normal / fast
  preload_all      = FALSE,                # TRUE walks the whole record into the browser cache after 3 s idle (local use)
  settle_ms        = 250,                  # with a region chosen: the histograms and the samples panel are drawn once the month has stood still this long
  export           = list(max_months = c(map = 120, dashboard = 24),    # the months one download of a range may hold (the Export dialog; rendered inside the download, about 19 s and 13 s at these limits)
                          max_rows = 3e6),                               # the rows the cell values of one data download may hold (the whole record is 1.9 million)
  layout           = "landscape"           # the panels on one screen: "landscape" (the map with the series under it, the key information, the histograms, the samples, the thumbnails and the red tide reports on the right; Holden's choice, 7 Nov 2026), "portrait" (the approved dashboards' arrangement) or "auto" (portrait in a tall window, landscape on a wide screen)
)
