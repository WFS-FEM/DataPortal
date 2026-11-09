# The integrated portal: every enabled product under one shared month control.
site <- list(
  title            = "WFS Portal",
  products         = c("redtide"),         # the Ecospace products join this vector when their bundles exist
  play_interval_ms = 200,
  speeds_ms        = c(500, 200, 100),
  preload_all      = FALSE,
  layout           = "landscape"
)
