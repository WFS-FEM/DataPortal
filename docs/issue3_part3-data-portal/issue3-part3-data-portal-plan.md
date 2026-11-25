# DataPortal #3, Part 3: the red tide data portal (tables and grids for a range of months and a region)

Plan of 24 Nov 2026, approved by Holden that day. His answers are recorded as P1 to P4 (P4 as he revised it on reading the first draft: NetCDF in place of GeoTIFF); the routine calls P5 to P19 change on his word. Copied here at step 0 from the approved plan file. The branch is `3-build-red-tide-data-export-portal`, which Holden created from the issue on GitHub.

## 1. Context

Issue [DataPortal#3](https://github.com/WFS-FEM/DataPortal/issues/3) (Holden, 4 Nov 2026; rewritten 24 Nov 2026 with five tasks; no comments). Parent: RedTideMaps#23. After the viewer (#1) and the figure exports (#2, #15), the user takes the data away, for a range of months and for the whole grid or a region:

1. Decide the tables and maps to export. Time series carry the total exposure and other metrics (1b), with columns for year-month (YYYY-MM), year and month.
2. The user chooses all data (every grid cell with its lat and long) or data aggregated by year and month (2b: other metrics again).
3. A workflow for the entire domain, on an interactive page with an easy "all months available" button. Then a bounding box given as coordinates, with checks that the exported data lies within the box.
4. Then a box the user draws.
5. Then, if possible, a free region (a lasso, or shading a region), with the same export workflow.

Outcome: a Data page in the app and a command-line twin that write these downloads, each one checked against its region before it is delivered, with nothing changed in the pre-render cache or in the figure exports.

## 2. What exists (verified 24 Nov 2026)

- **State.** `main` at `485db0a` in `C:/Repos/WFS-FEM/DataPortal` (the folder is renamed), in step with GitHub; no branch for #3 yet. In the renamed folder: 1,046 assertions in 21 s and 337 in the dataset's suite in 4 s, 0 failed. Cache keys `42c21f97` and `3d4bbc34`, 502 months each. Bundle at RedTideMaps `9d16411`, schema 1.1.
- **The product** (`make_product()`, `R/product.R`). `values` is 5,148 cells by 504 months, `NA` exactly off the data domain; 3,782 domain cells; 502 viewer months (1985-01 to 2026-10). 2.73% of the cell-months are above zero (51,872 of 1,898,564). 288 cells are flagged `atlantic` (232 land, 56 water); none carries data.
- **The metrics recompute exactly.** The 13 map columns of the bundle's summary (`exposure`, `n_pos`, the five classes, `n_ge10k`, `km2_ge10k`, `n_ge100k`, `n_ge1M`, `max_cells`, `max_cell`) come out of `values` over the domain cells with zero difference in all 502 months (`band_counts()` in `R/summary.R`, `>=` for the thresholds, `km2` of `grid.csv`). The same arithmetic over a region's cells gives the region's metrics.
- **The samples.** 181,411 rows: 137,082 on domain cells, 44,236 on cells the grid calls land (nearshore and estuarine samples, kept by the bundle), 93 north of the grid. None in the Atlantic-side box (the pipeline removes them). About half of the coordinates are stored one floating-point step off their six-decimal value (86,272 rows).
- **To reuse as they are.** `export_months()`, `write_lines_lf()`, the zip recipe and the write-then-rename pattern (`R/export.R`); `export_footer()`, `bundle_line()`, `attribution_text()` (`R/provenance.R`); `cell_at()` (`R/geometry.R`); `month_label()` (`R/cache.R`); `draw_series()` (`R/plot_series.R`); the image module and its grid message (`R/mod_map.R`, `www/panels.js`), by which the browser already turns a pointer position on the map into a longitude, a latitude and a cell (`www/hover.js`).
- **The pipeline's ASCII files are not a target.** They still carry numbers in the Atlantic-side box (positive in 94 months), where the bundle carries none (D19 of #1), and they print their first value in a 56-character form. The portal writes its own grids from the bundle.
- **Packages.** shiny 1.12.0, bslib 0.9.0, zip 2.3.3. ncdf4 1.24 and terra 1.8.80 are installed and are not dependencies. `check_packages()` loads every optional package at app start (`R/packages.R:13`).
- **The fixture bundle.** A 6 by 5 grid of cells 1/6 by 1/10 degree (not square), two viewer months, five cells above zero, seven samples on domain cells; guarded by an md5 manifest.

Measured with the real product (base R, this machine):

| download | rows or files | size | time |
|---|---|---|---|
| monthly table, whole record | 502 rows | about 0.1 MB | under 0.1 s |
| cell values, whole record, zeros included, written month by month | 1,898,564 rows | 103 MB; 8.2 MB zipped | 2.4 s to write, 1.8 s to read back and check, 4.6 s to zip |
| cell values, last 120 months, zeros included | 453,840 rows | 19 MB | 1.8 s |
| cell values, whole record, above zero only | 51,872 rows | 2.8 MB | 0.2 s |
| samples, whole record | 181,411 rows | 8.7 MB; 0.9 MB zipped | 1.1 s |
| ESRI ASCII, 502 months | 502 files | 10.7 MB; 0.5 MB zipped | 4.5 s |
| NetCDF through ncdf4, 502 months, doubles, compressed | 1 file | 0.42 MB | 0.11 s |

The third and fourth rows were measured with `write.csv` and coordinates at five decimals; at full precision they are about a quarter larger. Excel opens at most 1,048,576 rows. A test box from Tampa Bay to Charlotte Harbor (longitude -83.5 to -82, latitude 26.5 to 28) holds 231 data cells and 115,918 samples.

## 3. Decisions

Holden, 24 Nov 2026:

- **P1** The page: a "Data" page in the navbar beside Maps and About, with the choices, the map of the month shown with the region drawn on it, a summary of the download and the Download button. The Export button of the figures stays where it is.
- **P2** The monthly table carries, beside the exposure, all four groups: the bloom extent, the mean and the maximum, the FWC samples in the region, and the flags of how the month's map was made.
- **P3** Aggregation: monthly only, one row per month. No yearly or seasonal table.
- **P4** The single-file grid format is NetCDF, not GeoTIFF. Holden works with NetCDF and chose it on reading the first draft, which had GeoTIFF as the issue names it. It is written through `ncdf4`, optional: in the Suggests, loaded only inside a download, offered only where it is installed (as `gifski` is for the animation). Measured: the file read back holds the bundle's values exactly, and terra reads it with the right extent, cell size and a time axis. GeoTIFF through terra measured 0.55 MB as float32, equal to the bundle only within float precision; it is parked. Whether the public host carries ncdf4 is settled with #10.

Routine calls (stated to Holden with the questions; change on his word):

- **P5** One zip per download, always: the files asked for, the table of the region's grid cells and `README.txt`.
- **P6** Tables are CSV (no quotes, LF, `NA` for missing), led by `year_month` (YYYY-MM), `year` and `month` (MM). Numbers follow the bundle's rule (15 significant digits, 17 where 15 do not read back). A column that is the bundle's keeps the bundle's name.
- **P7** The spatial rule. A cell belongs to a box when its center is inside, the four edges included. A sample belongs by its own longitude and latitude, compared as the bundle stores them, with no tolerance. In the test box, four samples sit one floating-point step outside an edge (stored as 28.000000000000004 N and 26.499999999999996 N) and are left out, as the pipeline itself put them in cells outside the box; comparing at six decimals would take them in. The README counts the samples that close to an edge.
- **P8** Land and the Atlantic-side box are never in a table and are NODATA in a grid. A box that holds no data cell is refused with the reason.
- **P9** The cell values list every data cell of the region in every month, zeros included (the issue's "all grid cells"); a checkbox drops the zeros. One download holds at most 3,000,000 rows (`site$export$max_rows`; the whole record is 1,898,564 and grows by 3,782 a month). The page says when a table has more rows than Excel opens.
- **P10** Grids. ESRI ASCII per month in base R with the pipeline's header keys and NODATA and a `.prj` beside each; NetCDF as one file on time, lat and lon. Both are cropped to the rectangle of whole cells around the region. They are files for GIS: the Ecospace driver files remain the pipeline's, which still carry numbers in the Atlantic-side box, and a cropped grid does not fit the model's base map.
- **P11** Every download checks itself before it is delivered: the files are read back from disk and tested against the region and the product. A failed check delivers nothing. The README prints the checks.
- **P12** The monthly table has one set of 37 columns for every region, recomputed from the region's cells and samples. For the whole domain, 26 of them equal the bundle's summary.
- **P13** The drawing tools work on the existing map image with a small script and an SVG overlay, and no new package. The server decides which cells a region holds; the browser shades what it is told.
- **P14** A free region (task 5) is a set of grid cells, whatever tool made it; a sample belongs to it when its cell does. The lasso and the brush are tried as prototypes at step 6, and Holden chooses.
- **P15** The command-line twin: `scripts/export.R <product> data ...` makes every data download and the checkpoint samples.
- **P16** `ncdf4` is tested as installed without loading it; it loads inside a NetCDF download only. `shiny (>= 1.11.0)`, for coordinate inputs that commit on Enter or on leaving the field (`updateOn = "blur"`).
- **P17** One branch, which Holden creates from the issue, and one draft pull request "Part 3: data portal (closes #3)", with the steps in the issue's order. Holden may merge after step 4 and move tasks 4 and 5 to their own issues, as the GIF moved to #15.
- **P18** Nothing in the pre-render cache changes (keys `42c21f97`, `3d4bbc34`). `R/export.R`, its tests and the fixture bundle are not edited; the tests build in-memory variants of the fixture.
- **P19** The README of a download prints the quoted paragraphs of `ATTRIBUTION.md`, its one source, and names the source of the data, not the portal (#11, section 5). The citation and the data license reach every download through that file when #13 decides: a gate before a public release, not before the build.

Left to the checkpoints: the wording of the README and its cautions (A); the arrangement of the page (C); how the overlay marks the region (D); the lasso or the brush (F); who merges and deletes the branch (G).

## 4. Design

### 4.1 What the user gets

One download is one zip named for the months and the region: `redtide_data_201801-201812.zip` (the whole domain), `redtide_data_201801-201812_box_83.5W-82W_26.5N-28N.zip`, `redtide_data_201801-201812_cells_1a2b3c4d.zip` (a free region: eight characters of the md5 of its cell list).

| item (a checkbox on the page) | file in the zip | holds |
|---|---|---|
| Monthly table | `redtide_monthly_<months>[_<region>].csv` | one row per month, 37 columns (4.3) |
| Cell values | `redtide_values_<months>[_<region>][_positive].csv` | `year_month, year, month, cell, lon, lat, value` |
| FWC samples | `redtide_samples_<months>[_<region>].csv` | `year_month, year, month, cells, lon, lat, cell, water`: the bundle's rows in the region |
| Grids, ESRI ASCII | `ascii/redtide_values_<yyyymm>[_<region>].asc` and `.prj` | one grid per month |
| Grids, NetCDF | `redtide_values_<months>[_<region>].nc` | one file: the variable `redtide` on time, lat and lon |
| always | `redtide_grid[_<region>].csv` | the region as resolved: `cell, row, col, lon, lat, km2, depth_m, nearshore` of its data cells |
| always | `README.txt` | 4.5 |

### 4.2 The region (`R/region.R`)

A region is one of three kinds. `region_resolve(region, product)` is the one place that validates it and turns it into cells; the selection is the data cells (`domain`) among them.

| kind | a cell is in when | a sample is in when |
|---|---|---|
| whole domain | always | always: every row of the bundle, so `n_samples` equals the bundle's |
| box (west, east, south, north in decimal degrees, west negative) | its center is inside, the four edges included | its own longitude and latitude are inside (P7) |
| cells (a free region: a list of cell numbers) | it is listed | its bundle `cell` is listed |

- **Refusals, each with its reason:** a missing coordinate; a value that is not a longitude or latitude; a reversed box; a box outside the grid (with a hint when the longitudes lack their minus sign or look swapped with the latitudes); a box that holds no cell center (it names the nearest one); a box that holds only land or the Atlantic-side box.
- **A box partly outside the grid** is clipped, with a note.
- **The window** of a region is the smallest rectangle of whole cells around it. Its edges come from the grid's extent, never from the `cellsize` string (SCHEMA.md 3.6).

### 4.3 The monthly table (`R/data_tables.R`)

| group | columns |
|---|---|
| the month | `year_month` ("2018-09"), `year`, `month` ("09") |
| the region | `n_cells`, `km2_cells` |
| exposure | `exposure`: cells/L summed over the region's cells, unweighted, as the bundle defines it |
| mean and maximum | `mean` (exposure / `n_cells`; the schema's generic name), `max_cells`, `max_cell`, `max_lon`, `max_lat` |
| bloom extent | `n_pos`, `n_le1k`, `n_1k_10k`, `n_10k_100k`, `n_100k_1M`, `n_gt1M`, `n_ge10k`, `km2_ge10k`, `n_ge100k`, `km2_ge100k`, `n_ge1M`, `km2_ge1M` |
| FWC samples in the region | `n_samples`, `n_samples_water`, `n_samples_pos`, `s_le1k`, `s_1k_10k`, `s_10k_100k`, `s_100k_1M`, `s_gt1M`, `s_max` |
| how the map was made (the same for every region) | `use`, `fit_status`, `converged`, `viirs_status`, `hull_flagged` |

- New names: `n_cells`, `km2_cells`, `mean`, `max_lon`, `max_lat`, `km2_ge100k`, `km2_ge1M`, `s_max`. Every other name is the bundle's, so SCHEMA.md's definitions carry over.
- Left out, because they describe the whole map and would pass as regional: `hybrid_changed`, `n_changed`, `hull_span_km`, `samples_ge10k`, `in_ge10k`.
- The cell values are written month by month through a binary connection, so one month of text is in memory at a time and the progress bar has a step.

### 4.4 The grids (`R/data_grids.R`)

- **ESRI ASCII, base R.** Header keys as the pipeline writes them (`NCOLS`, `NROWS`, `XLLCORNER`, `YLLCORNER`, `CELLSIZE`, `NODATA_value`); values with 15 significant digits, rows north to south, single spaces, LF. `-3.4e+38` marks land, the Atlantic-side box and the window's cells outside the region. Refused for a grid whose cells are not square (the fixture's).
- **Cropped to the window.** The test box gives 18 by 18 cells with its lower-left corner at -83.5, 26.5.
- **NetCDF, ncdf4.** CF conventions, NetCDF-4 with compression. One variable, `redtide(time, lat, lon)`, in cells/L as doubles, missing (NaN) on land, in the Atlantic-side box and outside the region; `cell` and `km2` on lat and lon beside it. `lon` and `lat` are the bundle's cell centers, taken from `grid.csv` (centers recomputed from the extent differ in the last digits). `time` is the first day of each month in days since 1970-01-01, with `yrmo` beside it. A `crs` variable names WGS 84. The global attributes carry the title, the data line (`provenance_line()`), the bundle, the region and the cautions of the README.

### 4.5 The README and the check before delivery (`R/export_data.R`)

`export_spec_data()` validates a request (the pattern of `export_spec()`); `export_run_data()` writes the files into a temporary folder; `export_verify_data()` reads each one back from disk and tests it; the README is written with the result; only then is the zip built.

What is tested on the files as written:

| file | test |
|---|---|
| grid table | exactly the region's data cells; each center passes the region's rule; `cell_at(lon, lat)` returns the row's own cell |
| cell values | every cell is in the grid table; `lon` and `lat` equal its center; the rows per month equal `n_cells` (or every value is above zero); every value equals the product's |
| monthly table | exposure, counts and areas recomputed by a second path from the cell values; for the whole domain, equal to the bundle's summary |
| samples | every row passes the region's rule on its own coordinates; the count matches |
| grids | ESRI ASCII: centers rebuilt from the header as written. NetCDF: the coordinates and the months read back through ncdf4. In both, the cells with a value are exactly the region's, with the product's values; the rest missing |

`README.txt`, in this order: what the zip holds; the region (as given, the rule, as resolved to cells, km2 and window, the samples); the months; the files with their rows; a definition of every column, with the codes of `use`, `fit_status` and `viirs_status`; the checks; "Before you use the data"; the provenance (`export_footer()`, `bundle_line()`); the attribution (`attribution_text()`).

"Before you use the data" says that the maps are model products and not observations, that the method differs by month, that a zero is not a place sampled and found clean, that exposure grows with the number of cells (compare regions by the mean or the area), and what Excel does to "2018-09" and to tables over 1,048,576 rows.

### 4.6 The Data page (`R/mod_data.R`, `R/mod_region.R`)

- **Where.** One `nav_panel("Data")` per product (a `nav_menu` when there are several), started inside `mod_product_server()` beside the export module.
- **Layout**, as the approved sketch: the form (What, as checkboxes; Months, From and To with "All months available"; Region; the zeros), the map with its overlay, the series of the region's exposure over the months chosen, one summary line (what the download holds with its row counts, or why it cannot be made), the Download button.
- **The request** is a pure function of the inputs (`data_request()` to `export_spec_data()`); the download is `export_run_data()` under `withProgress()`, as in `R/mod_export.R`.
- **State.** Everything the user sets is an input set in the browser; the server never updates an input (the rule of `R/mod_export.R`). "All months available" sets the four selects in the browser (`www/range.js`).
- **The map** reuses `mod_map_ui()` and `mod_map_server()` unchanged, in a wrapper shaped by the style's size. Its id is "base": an id ending in "map" would collide with the lookups of `test-modules.R:83`. It follows the sidebar's month control only while the Data page is shown, so the Maps page sends no extra messages.
- **The series** is `draw_series()` on the region's monthly table in a `renderPlot`, drawn when the request changes, not per month.
- **The month range.** `R/month_range.R` lifts the From and To selects out of `export_dialog()`; the dialog calls them and its HTML stays identical (the 490 export assertions are the evidence).
- **A hook for screenshots.** `WFS_PORTAL_OPEN=data`, `data:box:<w>,<e>,<s>,<n>` and `data:cells` give the page its opening state.

### 4.7 The map tool, by stage (`www/region.js`)

An SVG overlay in the image's pixel units, and one new message, `"portal-region"`, that carries the server's verdict and cell mask.

| stage | what the user can do | how |
|---|---|---|
| step 4, a box by coordinates | type west, east, south and north; see the box and its cells on the map; read the pointer's longitude and latitude against a graticule at whole degrees | four numeric inputs; the server resolves the box and sends the mask; the overlay draws the box as typed, the outline of the cells it holds and a hatch over the cells outside |
| step 5, a drawn box | drag a rectangle on the map | pointer events (mouse, touch, pen); nothing is sent while the pointer moves; on release the script writes the four inputs, snapped outward to cell edges, so drawing is another way of typing |
| step 6, a free region | lasso an outline or shade cells with a brush; erase, undo, clear | the region is a set of cells held in the browser and sent at the end of each stroke as one input (5,148 characters of 0 and 1); the server validates it and answers with the mask it will export |

### 4.8 Files

**New.** `R/region.R`, `R/data_tables.R`, `R/data_grids.R`, `R/export_data.R`, `R/month_range.R`, `R/mod_data.R`, `R/mod_region.R`; `www/range.js`, `www/region.js`; `tests/testthat/test-region.R`, `test-data-tables.R`, `test-data-grids.R`, `test-export-data.R`, `test-data-page.R`; `docs/issue3_part3-data-portal/` (this plan, `README.md`, `checklist.md`, `figures/`, `.gitignore`, and the script that draws the box-check figure).

**Changed.**
- `scripts/export.R`: the `data` kind, `Rscript scripts/export.R redtide data <from>|all [<to>] [--region domain|box:<w>,<e>,<s>,<n>|cells:<file.csv>] [--items monthly,values,samples,ascii,netcdf] [--no-zeros] [--out <dir>] [--no-limit]`.
- `R/app_ui.R`, `R/app_server.R`, `R/mod_product.R`: the page and its server.
- `R/mod_export.R`: the two calls to the month-range functions.
- `www/portal.css`: the page's rules.
- `R/packages.R`, `scripts/check_packages.R`, `DESCRIPTION`: ncdf4 in the Suggests; `shiny (>= 1.11.0)`.
- `config/redtide.R`, `config/portal.R`: `max_rows`.
- `tests/testthat/helper-source.R`: the in-memory variants of the fixture (square cells, a land sample, a third month) and the pixel helpers now in `test-cache.R`.
- `README.md`: the page, the options, the command line, the tests.

**Not changed.** `R/export.R`, `R/plot_*.R`, `R/cache.R`, `R/style.R`, `R/mod_map.R`, `config/style/redtide.json`, `PLOT_VERSION`, `www/panels.js`, `www/hover.js`, `www/keys.js`, `www/series.js`, `tests/testthat/test-export.R`, the fixture bundle and its maker.

## 5. Steps and checkpoints

Step 0 starts when Holden has created the branch from the issue on GitHub. Each checkpoint pauses with evidence; commits follow Holden's word, split by type, messages ending "(issue #3, step N)".

| step | what | checkpoint and evidence | commits |
|---|---|---|---|
| 0 | `git pull`, the branch, the baseline (1,046 and 337), the docs folder with this plan, the draft pull request, the memory notes; the two leftovers of the handoff (the root README's 290 that is 337; the ending of #11 in its docs) | the folder; the pull request's link | docs |
| 1 | The tables for the whole domain, without a page: `R/region.R`, `R/data_tables.R`, `R/export_data.R`, the `data` kind of `scripts/export.R`, `max_rows`, tests | **A**: the whole record and the year 2018 from the command line; the 37 columns and the README's text for Holden's wording; times and sizes; the whole-domain table equal to the bundle's summary over 502 months; the cache untouched | feat, test, docs |
| 2 | The grids for the whole domain: `R/data_grids.R`, ncdf4 in the Suggests and the package check, tests that read the grids back | **B**: the grid of 2018-09 as ASCII and the NetCDF file of 2018 read back (header, dimensions, time axis, attributes, missing cells, values); times and sizes; Holden opens the NetCDF file in his own tools and one ASCII grid in a GIS | feat, test, build, docs |
| 3 | The Data page for the whole domain: `R/month_range.R` and the dialog's two calls, `R/mod_data.R`, the map, "All months available", the summary, the download, the hook, tests | **C**: the page's screenshot and the driver's log from headless Chrome (the link fetched, the map following the month, the export assertions unchanged); then Holden's click-through and real downloads | feat, test, docs |
| 4 | The bounding box by coordinates: the box and its refusals, the cropped grids, the Region inputs, the overlay, the series of the region, the checks | **D**: the checks of section 6 on the fixture and on the real grid; a figure drawn from a download itself (its cells and samples over the box); `data:box` screenshots in both looks of the overlay; Holden types boxes and downloads | feat, test, docs |
| 5 | Drawing the box: first a throwaway page with the pointer handlers for Holden's browsers and a tablet, then the drag, the snap and the busy state | **E**: the synthetic-drag log; then Holden's mouse and touch | feat, test, docs |
| 6 | A free region: prototypes of the lasso and the brush on the overlay; Holden chooses; then the cell-set region, its input, the tools, the region file in the zip and `cells:<file>` on the command line, tests | **F**: the prototypes, then the stroke log and a download of a drawn region; Holden draws | feat, test, docs |
| 7 | Docs: the repository README, the issue README with the numbers of the tests and tables, the checklist; the pull request ready | **G**: Holden's review; who merges and deletes the branch | docs |

## 6. Verification

- **The suites.** `testthat::test_dir("tests/testthat")` green at every step, the count reported (1,046 before); the dataset's 337 unchanged; one suite at a time.
- **The checks of the box (task 3)**, in `test-region.R` and `test-export-data.R`, on in-memory variants of the fixture and on the real grid:
  - every refusal message;
  - edges exactly on cell centers, and one floating-point step inside them;
  - a box smaller than a cell, with and without a center; a box on land, in the Atlantic-side box, and partly outside the grid;
  - seeded random boxes against a plain double loop over the cells;
  - additivity: a box and the rest of the domain sum to the whole domain, for the cells and (in four quadrants) for the samples;
  - the cell values sum to the monthly table; the whole-domain table equals the bundle's summary over 502 months;
  - the real test box: 231 data cells, 324 window cells, 115,918 samples;
  - the ASCII grids read back in base R and the NetCDF file through ncdf4; where terra is installed, its reading of both agrees (extent, cell size, months);
  - tampering: a row appended outside the region, a shifted header or a land cell in the selection each stop the run;
  - without ncdf4 (`available = FALSE`) the NetCDF file is refused, and the request never loads ncdf4.
- **A figure from a download itself**: the cells and samples of the downloaded files drawn over the map with the box, under `figures/`.
- **The page.** `shiny::testServer` on the module (the summary, a refusal, the download's names, the region message recorded, three regions in a burst leaving the last); a test that `R/mod_data.R` and `R/mod_region.R` hold no `update*Input`; the page test finds the Data panel.
- **The browser.** Headless Chrome by the recipe of #15, the page opened through `WFS_PORTAL_OPEN=data...`: the overlay aligned with the image at three window sizes; a synthetic drag sets four inputs at its release and none before; a stroke sends one input; the download link fetched and its name, type and size read. A real mouse, touch and real downloads are Holden's, recorded in `checklist.md`.
- **The command line.** `scripts/export.R redtide data ...` reproduces every sample; the files of a browser download and of the command line have the same md5, the README's date line aside.
- **The cache and the figure exports.** The keys unchanged; `scripts/prerender.R redtide` reports 502 months up to date in each palette; `test-export.R` not edited and green.

## 7. Parked notes

- Yearly and seasonal tables (P3). A wide layout of the cell values, a row per cell and a column per month (4.6 MB for the whole record).
- A polygon given by coordinates as a region of its own. Full-size grids with NODATA outside the region.
- GeoTIFF, through terra or from base R, if GIS users ask for more than the ASCII grids (P4).
- A background process for long downloads (`shiny::ExtendedTask`) once a host is measured, parked in #2 as well; pre-built files for the Ecospace layers (#10, section 5).
- Downloads per layer for the Ecospace products: the same functions take a product.
- Figures of a region in the zip (a cropped map, the region's series).
- Hiding the Maps controls of the sidebar on the Data page. The tests in CI.
- #13: the citation and the data license, before a public release.

## 8. Working rules for this issue

- Commands run from `/c/Repos/WFS-FEM/DataPortal`; Rscript by its full path (`/c/Program Files/R/R-4.5.1/bin/x64/Rscript.exe`); R files edited with the Edit and Write tools; never python. A longer R snippet reaches R through a PowerShell here-string: the Bash tool here mangles a here-document that carries quotes.
- `DataPortal.Rproj` and `.Rbuildignore` in the working tree are Holden's and are never staged.
- Every number in the README and the checklist comes from a test, a table or a script that was run.
- Pull requests merge with merge commits, never squash; Holden is asked who merges.
- The monthly update (`scripts/update.R redtide_5min --notes`) stays off this branch unless Holden asks.
- American English; cell counts as 10k, 100k, 1M cells/L.
