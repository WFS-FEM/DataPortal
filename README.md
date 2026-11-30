# DataPortal

This repository, WFS-FEM Data Portal, helps operationalize the West Florida Shelf Fisheries Ecosystem Modeling project by allowing data and model outputs to be (a) visualized and (b) exported. Currently, we've built interactive visualization tools and data export functions for the monthly red tide maps built by ([WFS-FEM/RedTideMaps](https://github.com/WFS-FEM/RedTideMaps)). Upcoming work will add on data visualization and export tools for the WFS-FEM Ecospace model outputs, e.g., for functional groups and fleets over time and space. 

The workflow described herein builds a Shiny application that reads data bundles the producing pipelines publish, fetched here at pinned commits, and is built so that a product is a bundle plus a product definition: the same modules draw any monthly layer on the same grid under one shared month control.

Status (November 2026): Part 1, the red tide visualization tool, is built ([#1](https://github.com/WFS-FEM/DataPortal/issues/1), pull request [#4](https://github.com/WFS-FEM/DataPortal/pull/4)); the red tide reports dataset and its box in the app ([#5](https://github.com/WFS-FEM/DataPortal/issues/5), pull requests [#6](https://github.com/WFS-FEM/DataPortal/pull/6) and [#7](https://github.com/WFS-FEM/DataPortal/pull/7)) are built; the exports of Part 2 ([#2](https://github.com/WFS-FEM/DataPortal/issues/2), pull request [#9](https://github.com/WFS-FEM/DataPortal/pull/9)) are built as images and PDF, in either map palette; the GIF animation over a range of months ([#15](https://github.com/WFS-FEM/DataPortal/issues/15), pull request [#16](https://github.com/WFS-FEM/DataPortal/pull/16)) is built; the data portal of Part 3 ([#3](https://github.com/WFS-FEM/DataPortal/issues/3), pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18)) is built: the Data Export page and the data downloads, for the whole domain, a bounding box or a free region. The plans and the designs are in `docs/issue1_part1-visualization/`, `docs/issue5_redtide-reports/`, `docs/issue2_part2-exports/`, `docs/issue15_gif-animation/` and `docs/issue3_part3-data-portal/`; the decisions behind the two-repository layout are in the RedTideMaps issue [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23) and its plan.

## Quick start

```
git clone https://github.com/WFS-FEM/DataPortal.git
cd DataPortal
Rscript scripts/check_packages.R                 # shiny, bslib, jsonlite, zip (+ ragg, gifski, ncdf4, testthat, png, pdftools, rsconnect optional)
Rscript scripts/fetch_bundle.R redtide_5min      # the red tide bundle from a local RedTideMaps clone (config/local.R) or from GitHub
Rscript scripts/prerender.R redtide              # every panel of every month as PNG under cache/, in both palettes (about 2 minutes, 93 MB)
Rscript -e "shiny::runApp('.', launch.browser = TRUE)"
```

On Windows without `Rscript` on the PATH, use the full path, for example `"C:/Program Files/R/R-4.5.1/bin/x64/Rscript.exe"`. The app also starts without the pre-render (it renders a month's panels on first view, about 0.2 s each), so a missing cache slows the first look but never stops the app.

## About the DataPortal 

Currently, the navbar has three pages: the Dashboard (the maps), Data Export (the data behind them: the next section), and About. The month control and the map palette in the sidebar serve both the Dashboard and the Data Export page.

The Dashboard page shows the following: the month's map with its count box and color bar; the key information (clipping method, nearshore hull fill, maximum cell, the areas above 10k, 100k and 1M cells/L, the month's exposure rank in the record); the four neighboring months as thumbnails (a click jumps to one); the grid cells by class and by value; the FWC samples of the month with one legend; the record series of the chosen metric with the month marked; and the red tide reports of the month. The presets use the landscape arrangement (the map with the series under it on the left; the key information, the histograms, the samples, the thumbnails and the reports on the right); `layout` in a preset can ask for the portrait arrangement of the approved dashboards, or "auto" to switch by the window's shape.

The "Red tide reports" box says what FWC's weekly status reports said about the month shown: how many reports and their dates (each a link to the archived page, the bulletin or the PDF), the headline sentence of the report that set the month's highest concentration, verbatim, with its link; the highest concentration category and whether it was a bloom (above 100,000 cells/L); the counties where the organism was found; fish kills and respiratory irritation as reported; the NOAA HAB-OFS bulletins of the month as the second source with their conditions sentence; and any reproduction on a third-party site. Months before 2001 say that no FWC status report existed; months with nothing retrieved say so. The data come from the dataset `datasets/redtide_reports/` (its README and SCHEMA.md), read through the notes contract of `R/notes_read.R`; nothing in the box is paraphrased.

The month control sits in the sidebar: the slider over the months with data (placeholder months after the last FWC sample date are not offered), year marks every five years (the last two digits: '85, '90), a year back, a month back, play and pause, a month forward, a year forward, the play speed, a jump to a year. Keys (the hint is at the foot of the sidebar, under the time series control): the left and right arrows step a month, the down and up arrows a year, Home and End jump to the ends, Space plays and pauses. The series plot is a slider too: press or drag on it to pick a month. Hover over the map to read the cell under the pointer ("Red tide: 584,321 cells/L"; "Land / NA" on land and in the Atlantic-side box) and over the series to read the month and its value ("2005-08 | 86,800,000 cells/L").

The "Export Maps" button in the sidebar opens a dialog preset to the month shown: the figures, where the Data Export page gives the data. It saves the map alone, or the one-page dashboard (the approved portrait page with the red tide reports of the month as text), for the month shown or for a range of months as one zip with a README, as PNG, TIFF or JPG at 300 or 150 dpi; or the year pages, one PDF with twelve maps a page and a closing page with the attribution, for a range of years. Every figure and every page carries a three-line footer: who made the maps, the data line (the repository and the commit of the bundle, the build date, the FWC sample end date, the sources) and the funding. A range holds at most 120 maps or 24 dashboards; the files are drawn when asked, under a progress bar, and nothing touches the pre-render cache. The dialog opens on the map palette the screen shows and offers both ("Map palette": ROYGB, Red); the choice there does not change the screen. The files of the default palette keep their names (`redtide_map_201809.png`), those of the other are marked (`redtide_map_201809_red.png`), and the README of a zip and the closing page of the PDF name the palette. One line in the dialog says what the download will hold, or why it cannot be made. The same exports run without a browser: `Rscript scripts/export.R redtide map 201809`, `Rscript scripts/export.R redtide map 201809 --palette red`, `Rscript scripts/export.R redtide dashboard 201801 201812 --format tif --dpi 150 --out exports`, `Rscript scripts/export.R redtide pdf 1985 2026`. The keys are ignored while the dialog is open, and opening it pauses the play.

The dialog also saves an animation: one GIF of the maps over a range of months, a frame a month (800 x 713 px). Each frame is the map as the screen shows it with the total exposure of every month of the record as a small inset, a line over time on white, where a thick red line marks the month of the frame. The speed is slow, normal or fast (2, 5 or 10 frames a second, the app's play speeds), and the animation loops: it ends on its last month and starts again at once. A box in the dialog ("Add a closing frame with the data provenance"), not ticked when it opens, adds a closing frame, held three seconds: the product and the months, the three footer lines, the bundle with its schema, the palette and the export date. It has no month limit: the whole record, 502 months, is one file of under 4 MB, drawn and encoded in about half a minute. The palette follows the dialog's choice (`redtide_201801-201812.gif`, `redtide_201801-201812_red.gif`). The frames are drawn when asked and encoded by the `gifski` package; where it is not installed the dialog does not offer the animation. From the command line: `Rscript scripts/export.R redtide gif 201801 201812`, with `--fps 10`, `--closing` or `--palette red`.

Every panel is a pre-rendered PNG served from `cache/`; no R graphics run while you step or play. The maps come in two palettes, the rainbow (the default) and a monochrome red, both from the bundle (`style.json`, `palettes`; RedTideMaps issue #26): the "Map palette" toggle in the sidebar, under the month buttons (ROYGB on one side, Red on the other), changes the map, the four neighboring months and the value histogram at once, since both palettes are pre-rendered. The map's color bar is spaced by the square root of the value, so 0, 10k and 100k cells/L have their own ticks; the map's colors are linear in the value between the palette's stops, exact zero is white, and 4M and above is one dark red. The browser preloads the months around the one shown. The footer and the About panel name the bundle commit, the build date, the FWC sample end date, the schema and the render key.

## The Data Export page and the data downloads

The Data Export page gives the data behind the maps, for a range of months and for the whole grid or a part of it ([#3](https://github.com/WFS-FEM/DataPortal/issues/3); the plan, the results and the checklist are in `docs/issue3_part3-data-portal/`). On its left: what to download (checkboxes), the months (From and To, and a button "All months available" that sets them to the whole record), the region, one line that says what the download will hold or why it cannot be made, and the Download button. On its right: the map of the month the sidebar shows, with the region drawn over it, and the series of the region's total exposure over the months chosen. Under them, "About the files" says what each file is, with a table of its columns.

One download is one zip, named for the months and the region (`redtide_data_201801-201812.zip`), with what was ticked:

| item | file in the zip | holds |
|---|---|---|
| Monthly table | `redtide_monthly_<months>.csv` | one row per month, 37 columns: the month (`year_month` as YYYY-MM, `year`, `month`), the region's cells and area, the exposure (cells/L summed over the region's cells), the mean and the maximum with its cell, the cells above zero by class, the cells and the area at or above 10k, 100k and 1M cells/L, the FWC samples taken in the region, and how the month's map was made |
| Cell values | `redtide_values_<months>.csv` | every grid cell of the region in every month, with its number, the longitude and latitude of its center and its value, zeros included (a checkbox leaves the zeros out) |
| Samples | `redtide_samples_<months>.csv` | the FWC FWRI samples taken in the region: the count, the sample's own longitude and latitude, the grid cell it falls in and that cell's type (water, coastal or outside) |
| Maps as ESRI ASCII grids | `ascii/redtide_values_<yyyymm>.asc` with a `.prj` | one grid per month, for a GIS |
| Maps as one NetCDF file | `redtide_values_<months>.nc` | the variable `redtide` on time, latitude and longitude (CF conventions), the bundle's values as doubles; offered where the `ncdf4` package is installed |
| always | `redtide_grid.csv` and `README.txt` | the region's grid cells with data (number, row, column, center, area, depth, the nearshore flag); the README states the region, the months, the files with their rows, every column, the checks made, what to know before using the data, the provenance and the attribution |

The region is one of three:

- **The whole domain**: every grid cell with data, 3,782 cells.
- **A bounding box**: west, east, south and north in decimal degrees (west of Greenwich is negative), typed into four fields or drawn by a drag across the map, where the box takes the whole grid cells under the drag. A grid cell belongs to the box when its center lies inside, the edges included; a sample by its own longitude and latitude.
- **A free region**: a set of grid cells, outlined with a lasso or shaded with a brush (1, 3 or 5 cells wide) on the map, stroke by stroke, with "Erase from it", Undo and Clear. A grid cell belongs to it when it is outlined or shaded; a sample when the grid cell it falls in is, so a land cell brings the samples of its coastal stations. The zip then carries the list of the cells as one more file (`redtide_region_cells_<mark>.csv`), which gives the same region back to the command line.

With a box or a free region the map shows what the region holds: a veil over the cells it does not hold, the box dashed or the outline of a free region along the cells' edges, and the lines of longitude and latitude at whole degrees; under the map, for any region, one line reads the longitude and latitude under the pointer. A mouse, a finger and a pen draw alike. A region that cannot be used (edges in the wrong order, a longitude without its minus sign, a box outside the grid, a region of land alone) is refused with its reason in place of the summary line. The names of a region's files carry the region (`redtide_data_201801-201812_box_83.5W-82W_26.5N-28N.zip`, `redtide_data_201801-201812_cells_c298dffc.zip`), and its grids are cropped to the rectangle of whole cells around it.

Land and the water without data (the Atlantic-side box) are in no table and are NODATA in a grid. Every download is read back from disk and checked against its region and the bundle before it is delivered: a failed check delivers nothing, and the README prints the checks. The cell values of one download hold at most 3 million rows (`export$max_rows` of the preset; the whole record of the whole domain is 1.9 million), and the page says when a table has more rows than a spreadsheet opens. Nothing touches the pre-render cache. The README of a download also says what the numbers are: model products, not observations; a zero is not a place sampled and found clean; the exposure is a sum and grows with the region.

The same downloads run without a browser:

```
Rscript scripts/export.R redtide data 201801 201812                                              # the monthly table of 2018, the whole domain
Rscript scripts/export.R redtide data all --items monthly,values,samples,ascii,netcdf            # everything of the whole record
Rscript scripts/export.R redtide data all --items values --no-zeros                              # the cell values above zero
Rscript scripts/export.R redtide data 201801 201812 --region box:-83.5,-82,26.5,28 --items monthly,samples
Rscript scripts/export.R redtide data all --region cells:redtide_region_cells_c298dffc.csv       # a free region, from the region file of a download
```

`--items` names what the zip holds (`monthly`, the default; `values`; `samples`; `ascii`; `netcdf`), `--region` the region (`domain`, the default; `box:<west>,<east>,<south>,<north>`; `cells:<file>`, a CSV file with a column `cell` or a file of cell numbers), `--out` the folder, and `--no-limit` lifts the row limit. Everything of the whole record is 1,010 files in a zip of 10 MB, written in 21 s; for a box from Tampa Bay to Charlotte Harbor (231 grid cells), 1.6 MB in 5 s.

Whether the data of a download are the pipeline's is checked from outside the app's code by `docs/issue3_part3-data-portal/data_accuracy_issue3.R`, which reads the files of downloads in base R against the bundle, the pipeline's own ASCII maps and its sample table (28 checks, none failed, November 2026).

## Products and configuration

- `config/products.R` is the product registry: one `product_def()` per product (today `redtide`: the bundle `redtide_5min` of RedTideMaps, its one layer, its panels, its style file, its notes folder `datasets/redtide_reports/data` for the reports box, and `credit`, the fixed wording of the footer on the exports).
- A preset chooses the site: `config/redtide.R` (the default: the standalone "Red Tide Maps" app, one product, no product tabs) or `config/portal.R` (the integrated portal, titled "WFS-FEM Data Portal", every enabled product). `app.R` takes the environment variable `WFS_PORTAL_CONFIG` if set, else `config/active.R` if present (gitignored; copy `config/active.example.R`), else `config/redtide.R`. Site options: `play_interval_ms` and `speeds_ms` (the play speeds), `preload_all` (TRUE lets the browser fetch the whole record after three seconds of quiet, for local use), `layout` ("landscape" in both presets; "portrait" or "auto"), `export` (what one download may hold: `max_months = c(map = 120, dashboard = 24)`, the months of a range of figures, and `max_rows = 3e6`, the rows of the cell values of a data download). Two environment variables help a check: `WFS_PORTAL_PROFILE=1` prints the time of every month change, and `WFS_PORTAL_OPEN` sets what a session opens on, for a look in a headless browser: `export` (or `export:range`, `export:pdf`, `export:dashboard`, `export:gif`) opens the Export dialog; `data` opens the app on the Data Export page, `data:box:<west>,<east>,<south>,<north>` on a box, and `data:cells` or `data:cells:<west>,<east>,<south>,<north>` on a free region (empty, or the grid cells of that box).
- `config/local.R` (gitignored; copy `config/local.example.R`) names the local RedTideMaps clone the fetch script copies from, and optionally `deploy_cmd` for `scripts/update.R --deploy`. Without it the fetch downloads from GitHub.
- `config/style/redtide.json` is the one place where the look of the red tide product is adjusted (colors, sizes, labels, the bins of the value histogram, the legend positions, the outline of the count box on the map: `map.info.border`, a color or `false` for none); it is laid over the display facts the bundle carries. A change there (or of `PLOT_VERSION` in `R/style.R` after a change of the plot code) gives the cache a new key: run `scripts/prerender.R redtide --prune` to rebuild it and drop the old folder. Each palette of the bundle has its own key and folder (`R/product.R`, `with_palette()`); the folder of the red palette holds only the panels drawn in the map colors (the map, the thumbnails, the value histogram), the others are read from the default palette's folder. `palette_labels` in the style file names the two sides of the toggle.

## Data flow

RedTideMaps writes `out/<res>min/bundle/` at the end of every pipeline run (its schema: `docs/issue23_portal-bundle/bundle-schema.md` there, copied into the bundle as `SCHEMA.md`). `scripts/fetch_bundle.R` copies that folder into `data/<bundle_id>/` at a pinned commit, verifies every file against the bundle's manifest (and, from a local clone, that the bundle describes the maps beside it), and records the commit in `data/<bundle_id>/FETCH.json`. `scripts/prerender.R` turns the bundle into the PNGs the app serves, under `cache/<bundle_id>/<key>/` (the key is a hash of the plot version, the style and the sizes, so the URLs are immutable and a restyle is a new folder); a year is re-rendered only when its content changed, so a monthly update renders the current year in seconds. The app reads the bundle and the cache and nothing else. The Atlantic-side box of the grid carries no data (RedTideMaps decision D19): the viewer draws it as water without values.

## Monthly update

1. In RedTideMaps: run the pipeline, commit the deliverables and the bundle together, push, note the commit.
2. Here: `Rscript scripts/update.R redtide_5min --notes` (from the local clone; or `--github --commit <sha>`), which fetches, rebuilds the red tide reports from the weekly snapshots that arrived (the dataset's `scripts/rebuild.R`: parse the new copies, recompile, the quick checks), pre-renders what changed, runs the tests and prints the `data:` commits to make; then commit and push.
3. Deploy, by whatever the host needs (none chosen yet); `scripts/update.R --deploy` runs the `deploy_cmd` of `config/local.R` when one is set.

Between the monthly updates, the workflow `.github/workflows/redtide_reports_snapshot.yml` stores FWC's live status page (and its regional tables and NOAA's conditions text) under `datasets/redtide_reports/raw/` on Wednesday and Friday nights, committing to `main` only when a report is new. What stays manual today lives on the RedTideMaps side (new VIIRS tifs by hand, the MODIS refresh opt-in, the hull-flag review, the commits).

## Deployment

The folder is the app. No host is chosen yet; the dependencies are kept to `shiny` (which brings `bslib`, `htmltools` and `jsonlite`) so that shinyapps.io, Posit Connect, a Shiny Server or a shinylive export all remain possible. `rsconnect::writeManifest()` resolves the dependencies (run as a dry check at the end of Part 1; its `manifest.json` is gitignored until a host deploys from git). An upload-style deploy carries the `cache/` folder with the app; a git-backed one needs the pre-render to run on the host or the cache committed. The data downloads are written when asked, inside the download, and need `zip`; the NetCDF file needs the optional `ncdf4` on the host, and without it the page does not offer that item and the rest works (whether a public host carries it is settled with the host, [#10](https://github.com/WFS-FEM/DataPortal/issues/10)).

## Repository layout

```
app.R                     the Shiny entry point: the preset, the products, the cache check, shinyApp()
DESCRIPTION               the dependencies, for installers and hosts
config/                   products.R (the registry), redtide.R and portal.R (presets), *.example.R (local copies), style/
R/                        the fetch, the bundle reader, the product contract, the style, the geometry, the summary lines,
                          the plot functions (plot_*.R), the cache (cache.R), the notes contract (notes_read.R),
                          the exports (provenance.R, plot_export.R, export.R, mod_export.R, month_range.R),
                          the data downloads (region.R, data_tables.R, data_grids.R, export_data.R, mod_data.R),
                          the app (app_ui.R, app_server.R, mod_*.R incl. mod_notes.R, about.R, packages.R)
scripts/                  check_packages.R, fetch_bundle.R, prerender.R, render_dashboard.R, render_notes_mockup.R, update.R,
                          export.R (the exports and the data downloads from the command line)
data/<bundle_id>/         the fetched bundles (tracked) with FETCH.json
datasets/redtide_reports/ the red tide reports dataset: its own README, SCHEMA.md, CITATION.cff, scripts, tests, the stored
                          texts (raw/), the notes folder the app reads (data/), the review checks (checks/); split into its
                          own repository at version 1.0
cache/                    the pre-rendered PNGs (gitignored)
www/                      portal.css, panels.js (the image swaps), keys.js (the keyboard and the play button), series.js (the series as a slider),
                          hover.js (the tips on the map and the series), preload.js, range.js ("All months available"),
                          region.js (the region over the map of the Data Export page), draw.js (the drawn box, the lasso and the brush)
tests/testthat/           the tests, the fixture bundle and the fixture notes folder
docs/issue<N>_<slug>/     one folder per issue: the plan, the figures approved at the checkpoints, the checklist
.github/workflows/        the weekly snapshot of FWC's status page for the reports dataset
```

## Adding a product

A product is a bundle on the schema (one grid, one or more layers, a per-month summary, optional point samples) plus a `product_def()` in `config/products.R` and a style file. The red tide bundle is the first instance; an Ecospace run would be one bundle with one layer per species or fleet, and `products_from_bundle()` turns its layers into products. The panels a product shows are named in its definition (`map`, `series`, `bands`, `dist`, `samples`, `thumbs`, `info`, `notes`); the modules compose what is named. The `notes` panel needs a notes folder (`notes = `): a folder of CSV and JSON with a manifest on the notes contract (`datasets/redtide_reports/SCHEMA.md`), one row of qualitative notes per month with the reports behind it; any product can carry one.

## Tests

`Rscript -e 'testthat::test_dir("tests/testthat")'`: the bundle reader, the product contract, the style and the cache key, the summary lines, the plot functions, the pre-render cache and the map region of the hover, the notes contract and the reports box, the Shiny modules, and the exports with their dialog (the footer, the three image formats, the zip, the PDF pages read back with pdftools where it is installed, the palette of an export, the animation's frames and its GIF read back block by block where gifski is installed, the downloads run on `shiny::testServer`), and the data downloads with their page (the region as the whole domain, a box and a free region, with every refusal; the tables; the ESRI ASCII grids read back in base R and the NetCDF file through ncdf4 where it is installed; the check before delivery, with files altered one line at a time; the Data Export page on `shiny::testServer`), on a fixture bundle and a fixture notes folder, with the checks of a box and of a free region also on the real bundle (2,749 assertions in November 2026, in about 35 s), plus the checklists of `docs/issue1_part1-visualization/checklist.md`, `docs/issue5_redtide-reports/checklist.md`, `docs/issue2_part2-exports/checklist.md`, `docs/issue15_gif-animation/checklist.md` and `docs/issue3_part3-data-portal/checklist.md` for the app in a browser. The dataset has its own tests: `Rscript -e 'testthat::test_dir("tests/testthat")'` from `datasets/redtide_reports/` (337 assertions).

## Data sources and attribution

See `ATTRIBUTION.md`: shown in the app's About panel, printed in the README of an exported zip and of a data download, and on the closing page of the exported PDF. The README of a data download and the attributes of its NetCDF file also carry the three footer lines, the data line with the bundle's commit among them. Every exported figure and page carries the three-line footer of the product (who made the maps, the data line, the funding; `credit` in `config/products.R`); the animation carries it on its closing frame, when the download asks for one. The red tide reports are FWC's weekly status reports and NOAA's HAB-OFS bulletins, compiled by rule in `datasets/redtide_reports/` (its README names the sources, the coverage and the review checks); not an FWC or NOAA product.

## License and authors

MIT (see `LICENSE`). Holden Harris, David Chagaris; the maps by the RedTideMaps pipeline (Chagaris, Vilas, Harris).
