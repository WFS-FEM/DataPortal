# Issue #2: export visualizations (Part 2 of the portal)

The figures of the viewer as files the user takes away: a month or a range of months as PNG, TIFF or JPG (the map alone or the one-page dashboard), and a PDF of year pages with twelve maps each, in either of the product's map palettes. The GIF animation over a range of months, part (c) of the issue, moved to its own issue, [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15), on 23 Nov 2026. Every exported figure carries a three-line footer: who made the maps, the data line (the bundle commit, the build date, the FWC sample date, the sources) and the funding. Issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), branch `2-export-visualizations`, pull request [#9](https://github.com/WFS-FEM/WFS-Portal/pull/9), November 2026. The plan, with Holden's decisions of 18 Nov 2026 (E1 to E12), is `issue2-part2-exports-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs; no check script, because the tests live in `tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request | the folder; the pull request | f508c05 (docs) |
| 1 | the images: the footer and the attribution, the map and the dashboard as PNG, TIFF or JPG, a range as a zip, the command-line script, the tests | A (approved 19 Nov 2026): the samples of four months under `figures/`, the wording of the footer, the times and sizes, the cache untouched | 5a67e90 (feat), 0793824 (test), docs |
| 2 | the year pages: twelve maps a page, one page a year, as one PDF | B (commit approved 19 Nov 2026; the attribution wording is with Holden): the PDF of 2005, 2018 and 2026 and of the whole record | 46498be (feat), cadca86 (test), docs |
| 3 | the dialog: the Export button in the sidebar, the downloads, the keyboard guard | C: the dialog in headless Chrome (screenshots, the keys, the pause, the progress bar), then Holden's click-through | bfcf281 (feat), baa9f1c (build), c7c1f7c (test), dbd8b07 (docs) |
| 3b | the two palettes of pull request #12 merged in; the palette of an export (RedTideMaps #26, item 4b) | C, with step 3: the red samples under `figures/`, the dialog in headless Chrome with its palette choice, then Holden's click-through in both palettes (done 23 Nov 2026: all downloads work in both palettes) | 3d8d70b (merge), 1a751c8 (feat), 8e51dc6 (test), docs |
| 4 | the README, this folder's results, the checklist | D: Holden's review of (a) and (b) | docs |
| 5 | the GIF: the encoder chosen from measurements, the animation, its option in the dialog | moved to issue #15 (Holden, 23 Nov 2026); the plan allowed merging before it (E10) | |

## Files

| File | What |
|---|---|
| `issue2-part2-exports-plan.md` | the plan as approved on 18 Nov 2026, with the decisions and the measurements behind them |
| `figures/` | the sample exports approved at the checkpoints |
| `checklist.md` | the verification of the plan's section 6, filled in as the steps complete |
| `comments/` | drafts of the comments posted to #2 (gitignored) |

## Results

### Step 1: the images (19 Nov 2026)

The samples under `figures/` are the map (300 dpi) and the dashboard (150 dpi here; the default export is 300 dpi) of September 2018, October 2005, September 1990 and October 2026. Each is written by the command-line script, for example `Rscript scripts/export.R redtide map 201809 --out docs/issue2_part2-exports/figures` and `Rscript scripts/export.R redtide dashboard 201809 --dpi 150 --out docs/issue2_part2-exports/figures`.

**The footer.** Every exported figure carries three lines in a strip under the figure, in Holden's wording of 19 Nov 2026:

```
Chagaris, Harris, Vilas, Yao, Hu, et al., West Florida Shelf Fisheries Ecosystem Modeling (WFS-FEM) Project
Data: WFS-FEM/RedTideMaps @ 537e38d | maps built 2026-11-18 | FWC FWRI red tide samples through 2026-10-21 | NOAA satellite imagery | USF Optical Oceanography satellite processing and analysis | UF Fisheries Ecosystem Modeling Lab spatial analysis and map products
Supported by the NOAA RESTORE Science Program, NA23NOS4510303, Operationalizing the West Florida Shelf ecosystem model and application to red tides, stock assessment, and catch advice for Gulf of Mexico reef fish
```

The commit, the build date and the sample date come from the bundle; the rest is the product's `credit` in `config/products.R`. The lines share one text size, 7.2 pt where the longest line fits the width and smaller where it does not, down to 5.4 pt; a line still too long then wraps between its parts. On the dashboard (12 in wide) the footer is three rows at 6.7 pt in a strip of 0.42 in. On the map (8 in wide) it is four rows at 5.4 pt in a strip of 0.45 in, the data line broken before its last part. The device is taller than the figure by the strip, so the figure keeps its size: the exported map is pixel-identical to the main panel rendered alone (a test). The schema version, which the issue lists for the provenance line, is not on the figure in this wording; the README of a zip prints it with the bundle ("Bundle redtide_5min, schema 1.0.").

**The dashboard page.** The approved portrait page of #1 with the red tide reports of the month as a text row under the series (E2), the links printed as their dates. The row has one height in every month, sized for the busiest months, so a quiet month leaves part of it blank (Holden, 19 Nov 2026: the blank space is fine). The page is 12 x 16.85 in with the row and the strip (12 x 13.5 in before). `draw_dashboard()` with its defaults still draws the approved page byte for byte.

**A range of months** arrives as one zip: the images and `README.txt` (what the zip holds, the footer lines, the bundle and its schema, the file list, the attribution from `ATTRIBUTION.md`). A zip holds at most 120 maps or 24 dashboards; a preset can change the limits (`site$export$max_months`). A request over the limit, or for a month outside the record, is refused with the reason ("142 months asked; a download of maps holds at most 120 months").

Times and sizes on this machine with ragg, as `scripts/export.R` prints them (the dashboard of September 2018, the busiest page):

| export | pixels | time | size |
|---|---|---|---|
| one map, PNG / TIFF / JPG | 2,400 x 2,275 at 300 dpi | 0.3 s | 130 / 350 / 778 KB |
| one dashboard, PNG / TIFF / JPG | 3,600 x 5,055 at 300 dpi | 0.7 to 0.8 s | 0.9 / 1.5 / 4.4 MB |
| one dashboard, PNG | 1,800 x 2,527 at 150 dpi | 0.5 s | 311 to 396 KB |
| 12 maps (2018), a zip of PNG | | 2.1 s | 1.2 MB |
| 120 maps (the limit), a zip of PNG / JPG | | 19.4 / 18.0 s | 11 / 46 MB |
| 24 dashboards (the limit), a zip of PNG / TIFF / JPG | | 13.3 / 9.6 / 13.8 s | 15 / 25 / 58 MB |

**Checks.** The test suite: 592 assertions, 0 failed (447 before this issue; 145 in `tests/testthat/test-export.R`). The cache is untouched: the key is still `cee56863`, `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date, and the 2,515 cached PNG files have the same md5 before and after the exports (`cache_info.json`, the pre-render's own record of its last run, is rewritten by that check run). Nothing changed in `R/plot_map.R`, `R/cache.R`, `R/style.R`, the style file or the plot version (E7).

**Changes to the plan.** The footer is three lines in Holden's wording, not the two of E8, and the product's credit is a list of the fixed wording (`by`, `samples`, `sources`, `funding`), not one string (E12). The `zip` package joined the Imports in this step, not in step 3, because the range export already needs it.

### Step 2: the year pages (19 Nov 2026)

`Rscript scripts/export.R redtide pdf 2018` writes `redtide_maps_2018.pdf`; with two years (`pdf 2005 2018`) the file has one page per year, `redtide_maps_2005-2018.pdf`. The samples under `figures/` are the PDFs of 2005, 2018 and 2026.

**The page.** US letter, portrait (E9), with a margin of 0.4 in. Twelve maps in calendar order, four rows of three, the layout of `fn.plot_redtide_stack()` in RedTideMaps. Each map sits under its month and the exposure line of the count box (E3). One color bar at the right serves the twelve maps. The product and the year are the page title, and the footer is at the foot, five rows at 6 pt. A month without a map says "no map" (November and December 2026). A closing page says what the pages show and prints the attribution of `ATTRIBUTION.md` (without the reports paragraph, since the pages show no reports), the bundle with its schema version and the export date.

**The device.** The base PDF device, `grDevices::pdf()`: vector text in Helvetica and the maps as embedded bitmaps, as in the pipeline's PDFs. That device draws every "-" as a minus sign. On these pages the hyphens are sent as the font's hyphen glyph (`device_text()` in `R/plot_export.R`), so "WFS-FEM" and the dates read, and copy out of the file, with plain hyphens; a test reads the text back with pdftools. The cairo PDF device was tried: it also keeps the hyphens and embeds Arial (1.4 MB for the record), but the land bitmap gets a gray fringe along the coast when poppler renders the page, so it was not chosen.

Times and sizes on this machine, as `scripts/export.R` prints them:

| export | pages | time | size |
|---|---|---|---|
| one year (2005, 2018, 2026) | 2 | 0.3 s | 40 / 39 / 32 KB |
| ten years (2010 to 2019) | 11 | 1.9 s | 303 KB |
| the whole record (1985 to 2026) | 43 | 7.7 s | 1.25 MB |

The year pages have no limit (E6). A year outside the record, or a month given where a year is expected, is refused with the reason ("No maps for the first year (1984): the record runs from 1985 to 2026").

**Checks.** The test suite: 648 assertions, 0 failed (201 in `tests/testthat/test-export.R`): the names and the refusals, the page count, and the text of the pages read back (the twelve month titles, an exposure line for each month with a map, "no map" for the others, the footer, the closing page, plain hyphens). The cache is untouched as before (the key `cee56863`, 502 months up to date, the 2,515 cached PNG files md5-identical), and the eight image samples of step 1 still come out byte for byte.

### Step 3: the dialog (19 Nov 2026)

The sidebar has an Export button under the series select. It opens a dialog preset to the month shown (E1). The dialog asks what to export (the map, the dashboard, the year pages); for the images the months (the month shown, or a range by month and year that opens on the year of the month shown), the format and the resolution; for the year pages a first and a last year. One line says what the download will hold, or, in red, why it cannot be made; the Download button shows only for a request that can be made. The download is rendered inside the request, under a progress bar (E6).

The code is `R/mod_export.R`: the button (`mod_export_ui()`), the dialog's tags (`export_dialog()`, a pure function), the request the inputs make (`export_request()`, which calls `export_spec()`), and the server (`mod_export_server()`). `www/keys.js` ignores the keys while a dialog is open and pauses the play when one opens. The presets carry the limits of a range (`export = list(max_months = c(map = 120, dashboard = 24))`). `WFS_PORTAL_OPEN=export` (or `export:range`, `export:pdf`, `export:dashboard`) opens the dialog when a session starts, for a look in a headless browser; the screenshots `figures/dialog_month.png`, `figures/dialog_range.png` and `figures/dialog_year_pages.png` were taken that way.

**Checked in a browser.** Headless Chrome 157, running in real time against the app with the real product, driven by a temporary page on the app's own origin that presses keys and clicks inside the app's page and reports what it sees (the page, its listener and its log are in the gitignored `hoard/browser_check/`; a one-off check, not a repository test):

| what was done | what the page showed |
|---|---|
| ArrowLeft, no dialog | October 2026 became September 2026 |
| Export clicked | the dialog, "The month shown (September 2026)", "1 PNG file: the map of September 2026, 2,400 x 2,275 px at 300 dpi", the download link with its session address, not disabled |
| ArrowLeft, ArrowUp, Home with the dialog open | the month unchanged |
| Space with the dialog open | the play did not start |
| Export clicked while the months played | the play paused, the month held, the dialog named the month on screen |
| a range of 132 months | "132 months asked; a download of maps holds at most 120 months", the Download button hidden |
| a range of 120 months, Download clicked | the progress text from "1 of 120" to "120 of 120", the bar to 100%, closed at the end |
| the browser console | no message |

**Checks.** The test suite: 715 assertions, 0 failed (268 in `tests/testthat/test-export.R`): the button in the sidebar, the dialog's tags (the namespace on every input and on the download button, the presets, the limits), the requests the inputs make, and the server on `shiny::testServer` with the downloads run (a map, a zip, a refusal over the limit, the year pages, the dialog reopened on another month, the debug hook). What stays for a hand on the mouse: every download arriving under its name and opening (checklist item 12; done by Holden on 23 Nov 2026, step 3b).

### Step 3b: the two palettes and the palette of an export (23 Nov 2026)

**The merge.** Pull request [#12](https://github.com/WFS-FEM/WFS-Portal/pull/12) (RedTideMaps issue #26: the maps in two palettes, the rainbow as the default and a monochrome red, a toggle on the screen, a color bar spaced by the square root of the value) merged to `main` on 23 Nov 2026, and `main` was merged into this branch (`3d8d70b`). Two files conflicted, `R/mod_product.R` and the root README, and both sides were kept. The numbers of steps 1 to 3 above are of 19 Nov 2026, before that merge: the bundle at `537e38d`, schema 1.0, the cache key `cee56863`. Since the merge the bundle is at `9d16411` (maps built 2026-11-20), schema 1.1, and each palette has its own cache folder, `cd591953` for the rainbow and `936fe899` for the red.

**The palette of an export** (item 4b of RedTideMaps #26, left for this branch). The dialog has a "Map palette" choice above its summary line, with the names of the screen's toggle (ROYGB, Red). It opens on the palette the screen shows; a choice in the dialog does not change the screen. A product with one palette (a schema 1.0 bundle) has no choice, and its exports are unchanged. The files of the default palette keep their names; those of another palette are marked, so two downloads of a month do not share a name:

| request | default palette | red palette |
|---|---|---|
| one month, map | `redtide_map_201809.png` | `redtide_map_201809_red.png` |
| a range of months | `redtide_map_201801-201812_png.zip` | `redtide_map_201801-201812_red_png.zip` |
| year pages | `redtide_maps_2018.pdf` | `redtide_maps_2018_red.pdf` |

The line that says what a download holds ends with the palette when it is not the default ("1 PNG file: the map of September 2018, 2,400 x 2,275 px at 300 dpi, Red palette"). The README of a zip and the closing page of the PDF name the palette in either case ("Bundle redtide_5min, schema 1.1. Map palette: Red. Exported 2026-11-23."). From the command line: `Rscript scripts/export.R redtide map 201809 --palette red`; a palette the product lacks is refused with the ones it has ("No palette "blue" for Red Tide Maps (available: rainbow, red)").

The code: `export_spec()` takes the palette by name and the specification carries it; `export_run()` draws in the palette of the specification whichever palette the product object is in (`with_palette()` of `R/product.R`); `palette_line()` in `R/provenance.R` is the line of the README and the closing page; `mod_product_server()` passes the palette shown to `mod_export_server()`.

**The samples.** Every sample under `figures/` was written again by the commands of steps 1 and 2, now in the rainbow palette with the new color bar. Three samples in the red palette were added with `--palette red`: `redtide_map_201809_red.png`, `redtide_dashboard_201809_red.png` (150 dpi) and `redtide_maps_2018_red.pdf`. On the red dashboard the map, the four neighboring months and the value histogram are red; the class histogram, the samples and the series keep their colors, as on the screen. The three screenshots of the dialog were taken again through `WFS_PORTAL_OPEN`.

Times and sizes on this machine with ragg, as `scripts/export.R` prints them (sizes in KB of 1,024 bytes):

| export | time | size |
|---|---|---|
| one map, PNG, September 2018, rainbow / red | 0.3 s | 135 / 134 KB |
| one dashboard, PNG at 300 dpi, September 2018 | 0.8 s | 918 KB |
| one dashboard, PNG at 150 dpi (the four samples) | 0.5 s | 314 to 401 KB |
| 12 maps (2018), a zip of PNG | 2.1 s | 1,245 KB |
| 120 maps (the limit, Nov 2016 to Oct 2026), a zip of PNG, rainbow / red | 20.2 / 21.1 s | 11,922 / 11,871 KB |
| 24 dashboards (the limit, 2018 and 2019), a zip of PNG | 14.2 s | 17,218 KB |
| year pages, one year (2005, 2018, 2026) | 0.3 s | 42 / 40 / 33 KB |
| year pages, ten years (2010 to 2019) | 2.2 s | 317 KB |
| year pages, the whole record, 43 pages, rainbow / red | 8.6 / 8.6 s | 1,300 / 1,300 KB |

**Checked in a browser.** Headless Chrome 157 in real time against the app with the real product, by the driver page of step 3 rewritten for the palettes (`hoard/browser_check/palette_check.html` and its log, gitignored; a one-off check):

| what was done | what the page showed |
|---|---|
| the app opened | the toggle on the page, off; the map and the neighboring months from the cache folder `cd591953` |
| Export clicked | the palette choice in the dialog (ROYGB, Red), ROYGB selected; "1 PNG file: the map of October 2026, 2,400 x 2,275 px at 300 dpi" |
| the toggle clicked | the map and the neighboring months from `936fe899` |
| Export clicked | Red selected; the summary ending ", Red palette"; the download link with its session address, not disabled |
| ArrowLeft and ArrowUp with the dialog open | the month unchanged |
| ROYGB chosen in the dialog | the summary without the palette; the screen still red |
| Red chosen again; the dashboard, then the year pages | "1 PNG file: the dashboard of October 2026, 3,600 x 5,055 px at 300 dpi, Red palette"; "1 PDF file: the maps of 2026, twelve months a page, 1 year page and a closing page, US letter, Red palette" |
| Download clicked for the red map and for the red year pages | the progress notification, then closed; the dialog still open |
| the download link fetched inside the app's page | `redtide_maps_2026_red.pdf` (application/pdf, 33,705 bytes, %PDF); `redtide_map_202610_red.png` (image/png, 132,123 bytes, the PNG signature); `redtide_map_202601-202610_red_png.zip` (application/zip, 995,169 bytes, PK); `redtide_dashboard_202610.png` in the rainbow (742,988 bytes) |
| the dialog closed, the toggle clicked off, Export clicked | the screen red until the toggle; then ROYGB selected in the dialog |
| the browser console | no message |

Headless Chrome saves no downloaded file, so the names above are what the server sends for the link; the files arriving in a browser and opening were left to Holden's click-through (checklist item 12), done on 23 Nov 2026: all downloads work in both palettes.

**Checks.** The test suite: 877 assertions, 0 failed (338 in `tests/testthat/test-export.R`; 807 on the merged tree before the palette of an export, 539 of them from `main`). The cache is untouched by the exports: after them `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date for each palette (2,515 files and 61.6 MB for the rainbow, 1,507 files and 31.2 MB for the red).

**Changes to the plan.** The GIF, step 5, moved to issue #15 (Holden, 23 Nov 2026). The palette of an export was added to this issue from RedTideMaps #26 (Holden, 23 Nov 2026). The cache key named in E7 and in checklist item 8 changed with the palettes of pull request #12; the exports still change nothing in the cache code, the style file or the plot version.

### After issue #15: the image samples written again (23 Nov 2026)

Issue [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15) took the gray outline off the count box of the map (the style's `map.info.border`; Holden, 23 Nov 2026). The count box is part of the main panel, so the map and the dashboard exports draw it without the outline, as the screen does. On Holden's word the ten image samples under `figures/` were written again by the commands of step 1, with `--palette red` for the two red ones: the maps at 129 to 136 KB, the dashboards at 150 dpi at 314 to 401 KB, 0.3 to 0.6 s each, as `scripts/export.R` prints them. The four PDFs were left, because the year pages have no count box, and so were the three screenshots of the dialog, which show the dialog of this issue (the animation of #15 added a fourth choice). The numbers of the steps above are of their dates.
