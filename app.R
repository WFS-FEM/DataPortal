# The Shiny entry point. The preset names the site and the enabled products; each product is built
# once here, outside the server, and shared across sessions; the cache's fixed images are made sure
# of; then shinyApp(app_ui, app_server). shiny sources R/ on its own before this file runs (the
# scripts and the tests source it explicitly).
#
# The preset, in this order: the environment variable WFS_PORTAL_CONFIG (a file path), else
# config/active.R when present (gitignored, local use), else config/redtide.R (the standalone
# "Red Tide Maps"). Set WFS_PORTAL_PROFILE=1 to print the time of every month change's flush.
#
# The data: data/, cache/ and the notes folders are read from this folder, or from the folder the
# environment variable WFS_PORTAL_DATA names (the same layout elsewhere; R/product.R, data_root()).
check_packages()
config_file <- Sys.getenv("WFS_PORTAL_CONFIG", "")
if (!nzchar(config_file)) config_file <- if (file.exists("config/active.R")) "config/active.R" else "config/redtide.R"
source(config_file, local = TRUE)   # local: the files see the functions of R/, which shiny sources into this app's environment
if (!exists("site") || !is.list(site)) stop("The preset ", config_file, " must define the list `site`", call. = FALSE)
source("config/products.R", local = TRUE)
enabled <- lapply(site$products, function(id) {
  def <- products[[id]]
  if (is.null(def)) stop("The preset enables the product \"", id, "\", which config/products.R does not define", call. = FALSE)
  make_product(def, read_bundle(data_path("data", def$bundle)), root = ".")
})
names(enabled) <- site$products
for (p in enabled) for (nm in palette_names(p)) ensure_cache(with_palette(p, nm), ".")   # every palette's fixed images
message(runtime_line(enabled))   # one line for the host's log: R, the renderer, the font, the cache's folder, a thumbnail against the cache
shiny::addResourcePath("cache", data_path("cache"))
region_store_register()   # the pictures drawn for a region (issue #19): a folder under tempdir(), a folder per session in it
shiny::shinyApp(app_ui(site, enabled), app_server(site, enabled))
