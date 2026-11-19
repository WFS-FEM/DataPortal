# The product registry of the portal: one product_def() per product (R/product.R).
# A product is a bundle on the RedTideMaps bundle schema (data/<bundle_id>/) plus one of its layers,
# the panels it shows and the style file that adjusts its look. The presets (config/redtide.R,
# config/portal.R) choose which products a site enables.
products <- list(
  redtide = product_def(
    id         = "redtide",
    name       = "Red Tide Maps",
    short      = "Red tide",
    bundle     = "redtide_5min",
    layer      = "redtide",
    source     = list(repo = "WFS-FEM/RedTideMaps", path = "out/5min/bundle", branch = "main"),
    panels     = c("map", "series", "bands", "dist", "samples", "thumbs", "info", "notes"),
    style_file = "config/style/redtide.json",
    info       = "info_lines_redtide",   # the function (R/summary.R) that writes the key-information lines of a month
    notes      = "datasets/redtide_reports/data",   # the notes folder (R/notes_read.R): FWC's red tide reports month by month
    credit     = list(   # the fixed wording of the three footer lines of an exported figure (R/provenance.R; wording: Holden, 19 Nov 2026; the full text: ATTRIBUTION.md)
      by      = "Chagaris, Harris, Vilas, Yao, Hu, et al., West Florida Shelf Fisheries Ecosystem Modeling (WFS-FEM) Project",
      samples = "FWC FWRI red tide samples",   # the data line: "Data: <repo> @ <commit> | maps built <date> | <samples> through <date> | <sources>"
      sources = c("NOAA satellite imagery", "USF Optical Oceanography satellite processing and analysis",
                  "UF Fisheries Ecosystem Modeling Lab spatial analysis and map products"),
      funding = "Supported by the NOAA RESTORE Science Program, NA23NOS4510303, Operationalizing the West Florida Shelf ecosystem model and application to red tides, stock assessment, and catch advice for Gulf of Mexico reef fish"))
)
# Later: products <- c(products, products_from_bundle("ecospace_<run>_5min", panels = c("map", "series", "thumbs", "info"),
#                      style_file = "config/style/ecospace.json"))   # one product per layer (species or fleet)
