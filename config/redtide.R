# The default preset: the standalone "Red Tide Maps" application (one product, no product tabs).
site <- list(
  title            = "Red Tide Maps",
  products         = "redtide",
  play_interval_ms = 200,                  # the default auto-play speed
  speeds_ms        = c(500, 200, 100),     # the speed select: slow / normal / fast
  preload_all      = FALSE,                # TRUE walks the whole record into the browser cache after 3 s idle (local use)
  layout           = "landscape"           # the panels on one screen: "landscape" (the map with the series under it, the key information, the histograms, the samples, the thumbnails and the red tide reports on the right; Holden's choice, 7 Nov 2026), "portrait" (the approved dashboards' arrangement) or "auto" (portrait in a tall window, landscape on a wide screen)
)
