# The default preset: the standalone "Red Tide Maps" application (one product, no product tabs).
site <- list(
  title            = "Red Tide Maps",
  products         = "redtide",
  play_interval_ms = 200,                  # the default auto-play speed
  speeds_ms        = c(500, 200, 100),     # the speed select: slow / normal / fast
  preload_all      = FALSE                 # TRUE walks the whole record into the browser cache after 3 s idle (local use)
)
