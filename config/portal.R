# The integrated portal: every enabled product under one shared month control.
site <- list(
  title            = "WFS-FEM Data Portal",
  products         = c("redtide"),         # the Ecospace products join this vector when their bundles exist
  play_interval_ms = 200,
  speeds_ms        = c(500, 200, 100),
  preload_all      = FALSE,
  export           = list(max_months = c(map = 120, dashboard = 24),    # the months one download of a range may hold
                          max_rows = 3e6),                               # the rows the cell values of one data download may hold
  layout           = "landscape"
)
