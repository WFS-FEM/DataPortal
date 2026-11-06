# The About panel: what the maps are and who made the data (the text of ATTRIBUTION.md), then the
# provenance of every enabled product: the bundle, the commit it was fetched at, the commit that last
# changed the maps, the build date, the sample end date, the schema and the render key.
about_ui <- function(site, products) {
  a <- function(href, text) htmltools::tags$a(href = href, text, target = "_blank")
  htmltools::div(class = "about",
    htmltools::h3("About"),
    htmltools::p("The red tide maps are produced by the ", a("https://github.com/WFS-FEM/RedTideMaps", "WFS-FEM/RedTideMaps"),
      " pipeline (Chagaris, Vilas, Harris; MIT license) on the West Florida Shelf Ecospace grid (",
      a("https://www.nature.com/articles/s41598-023-29327-z", "Vilas et al. 2023"),
      "), as part of the project \"Operationalizing the West Florida Shelf ecosystem model and application to red tides, stock assessment, and catch advice for Gulf of Mexico reef fish\" (PI David Chagaris, University of Florida)."),
    htmltools::p("In situ ", htmltools::em("Karenia brevis"), " cell counts: Florida Fish and Wildlife Conservation Commission, Fish and Wildlife Research Institute, Harmful Algal Bloom (HAB) Events layers of the FWC GIS Open Data (ArcGIS REST services). ",
      "Satellite bloom detection: University of South Florida Optical Oceanography Laboratory (PI Chuanmin Hu), monthly VIIRS red tide probability maps (Hu et al. 2015; Yao et al. 2023) and MODIS nFLH served by NOAA CoastWatch ERDDAP (Hu et al. 2005). Model: sdmTMB."),
    htmltools::p("The maps are model products, not observations, and not an FWC or USF product; the RedTideMaps README describes the method and its limits. The application's own code is MIT licensed."),
    if (any(vapply(products, function(p) !is.null(p$notes), logical(1))))
      htmltools::p("Red tide status reports (the \"FWC red tide reports\" box): Florida Fish and Wildlife Conservation Commission, Fish and Wildlife Research Institute, weekly red tide status reports (2001 to present), retrieved from myfwc.com, FWC's GovDelivery bulletins and the Internet Archive's Wayback Machine; second source: NOAA National Ocean Service, Harmful Algal Bloom Operational Forecast System bulletins (2005 to 2021), NCEI accessions. ",
        "Compiled by rule, every quote verbatim and every report linked, in the dataset ", a("https://github.com/WFS-FEM/WFS-Portal/tree/main/datasets/redtide_reports", "redtide_reports"),
        " (its SCHEMA.md and CITATION.cff describe and cite it); months before 2001 have no FWC status report. Not an FWC or NOAA product."),
    htmltools::h4("Data"),
    htmltools::tags$ul(lapply(unname(products), function(p) {
      s <- p$source
      sha <- function(x) if (is.null(x)) "none" else substr(x, 1, 7)
      htmltools::tags$li(
        htmltools::strong(p$name), sprintf(": bundle %s, schema %s, ", p$bundle_id, s$schema_version),
        "fetched from ", a(sprintf("https://github.com/%s/tree/%s/%s", p$origin$repo, s$fetched_commit, p$origin$path), sprintf("%s @ %s", p$origin$repo, sha(s$fetched_commit))),
        if (!is.null(s$fetched_at)) sprintf(" on %s", substr(s$fetched_at, 1, 10)) else "",
        sprintf("; the maps last changed at %s; built %s", sha(s$ascii_commit), if (is.null(s$built_at)) "unknown" else substr(s$built_at, 1, 10)),
        if (!is.null(s$samples_to)) sprintf("; FWC samples through %s", s$samples_to) else "",
        sprintf("; %d months shown (%s to %s)", length(p$viewer_months), month_short(p$viewer_months[1]), month_short(p$viewer_months[length(p$viewer_months)])),
        sprintf("; render key %s.", p$key),
        if (!is.null(p$notes)) sprintf(" Reports: %s %s, %s reports, built %s, through %s.", p$notes$meta$notes_id, p$notes$meta$version,
                                       format(p$notes$meta$counts$n_reports, big.mark = ","), substr(p$notes$meta$built_at, 1, 10), month_short(p$notes$meta$months$last)) else "")
    })),
    htmltools::p(class = "about-note", "The month control offers the months with data; months after the last FWC sample date are not shown. ",
      "Keys: the left and right arrows step a month, Home and End jump to the ends, Space plays and pauses."))
}
