# Copy this file to config/active.R (gitignored) to choose the preset on this machine; app.R reads
# the environment variable WFS_PORTAL_CONFIG first, then config/active.R, then config/redtide.R.
source("config/portal.R", local = TRUE)
# site$preload_all <- TRUE   # local use: let the browser preload the whole record
