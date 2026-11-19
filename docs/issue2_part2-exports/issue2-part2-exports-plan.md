# WFS-Portal #2, Part 2: export visualizations (PNG, TIFF, JPG, PDF, GIF)

Plan of 18 Nov 2026, approved by Holden that day; his four answers are recorded as E1 to E4. Copied here at step 0 from the approved plan file. One change since: the branch is `2-export-visualizations`, which Holden created from the issue on GitHub, not the `2-part2-exports` the plan first named.

## 1. Context

Issue [WFS-Portal#2](https://github.com/WFS-FEM/WFS-Portal/issues/2) (Holden, 4 Nov 2026; assigned and put on the project board 18 Nov 2026; no comments). After the visualization tool of #1, the user takes the figures away:

- (a) a single month or a range of months as PNG, TIFF or JPG, the dashboard or the map alone, at export size;
- (b) a PDF of maps over a range of years, 12 months per page, the layout of `fn.plot_redtide_stack()` in RedTideMaps;
- (c) later, after (a) and (b) work, a GIF animation over a range, built from the cached map frames.

The issue fixes the `zip` package for ranges, leaves `gifski` or `magick` open, and requires a provenance line on every export (the bundle commit, the build date, the FWC date, the schema version). `ATTRIBUTION.md` says its text is printed on every export.

Outcome: an Export button in the app and a command-line twin that write those files, with nothing in the pre-render cache changed.

## 2. What exists (verified 18 Nov 2026)

- #1 closed (PR #4). #5 added the "Red tide reports" box (PRs #6, #7). PR #8 changed the palette. Main at cb3f300: cache key `cee56863`, `PLOT_VERSION` "3", 447 assertions, 502 viewer months.
- Every `draw_*` function draws on the current device and reads nothing from disk. `draw_dashboard()` is the portrait page approved in #1 (12 x 13.5 in); it has no reports box, and the presets show the landscape arrangement on screen.
- `style$sizes$export` is 2400 x 2140 at 300 dpi, the main panel's shape. `product$source` carries `fetched_commit`, `built_at`, `samples_to`, `schema_version`.
- `style_hash()` hashes the whole style, so a new key in `config/style/redtide.json` would re-key the cache. This plan adds none.
- Installed: zip 2.3.3 (no dependencies), gifski 1.32 (needs Rust where no binary exists), magick 2.9.1 (needs ImageMagick on the host), ragg 1.5.0 (`agg_png`, `agg_jpeg`, `agg_tiff`), png, pdftools. Not installed: tiff, future, shinytest2, chromote.

Measured with the real product (ragg, this machine):

| export | time | size |
|---|---|---|
| map alone, 2400 x 2140 at 300 dpi, PNG / TIFF (LZW) / JPG (q 90) | 0.14 / 0.11 / 0.11 s | 83 / 284 / 542 KB |
| dashboard 12 x 13.5 in at 150 dpi, PNG | 0.31 s | 283 KB |
| dashboard at 300 dpi, PNG / TIFF / JPG | 0.45 s | 0.65 / 1.1 / 2.6 MB |
| one year page (4 x 3 maps), `pdf()`; all 42 years | 0.24 s; 7.5 s | 36 KB; 1.2 MB |
| GIF from cached frames, gifski: 24 at 1200 px; 120 at 800 px | 1.1 s; 2.3 s | 0.4 MB; 1.5 MB |

## 3. Decisions

Holden, 18 Nov 2026:

- **E1** The controls: one "Export" button in the sidebar under "Time series"; it opens a dialog preset to the month shown.
- **E2** The dashboard export: the approved portrait page with the reports box added as a text block (links printed as their dates) and the provenance under it.
- **E3** PDF year pages: each small map prints its month and one line with the total exposure.
- **E4** The GIF encoder is decided at the GIF stage, from measurements of both.

Routine calls (stated to Holden with the questions; change on his word):

- **E5** `zip` joins the Imports; the GIF package joins the Suggests, and the animation is offered only where it is installed.
- **E6** Rendering runs inside the download, with a progress bar. Ranges are capped per download in the preset: `site$export$max_months = c(map = 120, dashboard = 24)`, defaults in code. The PDF and the GIF may cover the whole record. Worst cases under the caps: 17 s for 120 maps, 11 s for 24 dashboards.
- **E7** Nothing in `R/plot_map.R`, `R/cache.R`, `R/style.R`, `config/style/redtide.json` or `PLOT_VERSION` changes. Export sizes come from the style's existing entries; the few new constants (dpi choices 300 and 150, JPG quality 90, TIFF LZW, the letter page) live in `R/export.R`. The key stays `cee56863`.
- **E8** Provenance and attribution: a single image carries two small lines in a bottom strip (the provenance line, the product's short credit); the device is made taller by the strip so the figure keeps its size. A zip adds `README.txt` (provenance, the full attribution, the file list). The PDF prints the line on every page and the full attribution on a closing page.
- **E9** The PDF: US letter, portrait, `grDevices::pdf()` (vector text, maps as embedded rasters, as the pipeline PDFs).
- **E10** One branch, `2-export-visualizations` (created by Holden from the issue on GitHub), one draft PR "Part 2: exports (closes #2)". The GIF stage starts after Holden confirms (a) and (b) in the app; he may merge before it.
- **E11** A command-line twin, `scripts/export.R`, makes every export without a browser and makes the checkpoint samples reproducible.
- **E12** The full attribution has one source, the quoted paragraphs of `ATTRIBUTION.md`. The short credit is a new optional field of the product definition. Both wordings are Holden's to approve at checkpoint A.

## 4. Design

### 4.1 New files

| file | holds |
|---|---|
| `R/provenance.R` | `provenance_fields(product)`; `provenance_line(product)` ("Red Tide Maps. Data: WFS-FEM/RedTideMaps @ 537e38d; maps built 2026-11-18; FWC samples through 2026-10-21; bundle schema 1.0.", "local copy" without a fetch record); `attribution_text(root)` (the quoted paragraphs of `ATTRIBUTION.md`, markdown marks stripped) |
| `R/plot_export.R` | drawing only, current device: `draw_footer(lines, cex)` (bottom outer margin, shrunk to the width); `draw_export_map(product, yrmo, footer)` (`draw_panel(product, "main", yrmo)` above the footer); `draw_year_page(product, year, footer)` |
| `R/export.R` | the only code that opens export devices or writes export files: `export_formats()`; `render_image(file, format, width, height, res, expr)` (ragg when installed, else the cairo devices; temp name then rename, as `render_png()`); `export_limits(site)`; `export_spec(product, what, format, from, to, dpi, limits)` (the validated request: ok, message, months or years, the download name, the summary line); `export_readme(product, spec)`; `export_run(product, spec, file, root, progress)` (image, zip, PDF; later GIF) |
| `R/mod_export.R` | `mod_export_ui(id)` (the sidebar button); `export_dialog(ns, product, yrmo, site)` (the dialog's tags, a pure function); `mod_export_server(id, product, month, site, root)` |
| `scripts/export.R` | `Rscript scripts/export.R <product_id> <map|dashboard|pdf|gif> <from> [<to>] [--format png|tif|jpg] [--dpi 300] [--out <dir>]`, in the pattern of `scripts/render_dashboard.R` |
| `tests/testthat/test-export.R` | section 6 |
| `docs/issue2_part2-exports/` | the plan copy, `README.md`, `checklist.md`, `figures/`, `.gitignore` (hoard, html, comment drafts) |

### 4.2 Changed files

- `R/plot_dashboard.R`: `draw_dashboard(..., notes = FALSE, footer = NULL)`. The defaults draw today's page. `notes = TRUE` adds a sixth row with the reports text through `draw_info()`; the approved panels keep their sizes and the page grows by that row.
- `R/notes_read.R`: `notes_text_lines(notes, yrmo)`, the box's lines as plain text, built on `notes_lines()`.
- `R/product.R`, `config/products.R`: the optional `credit` field, carried to `product$credit`.
- `R/mod_product.R`: the button in `mod_product_sidebar_ui()`; `mod_export_server()` started in `mod_product_server()`.
- `www/keys.js`: keys are ignored while a dialog is open; opening the dialog pauses play. `www/portal.css`: the button and the dialog's few rules.
- `R/packages.R`, `scripts/check_packages.R`, `DESCRIPTION`: zip required; the GIF package optional.
- `config/redtide.R`, `config/portal.R`: the `export` limits.
- `README.md`: the app section, the options, the layout, the tests, the status line.

Reused as they are: `draw_panel`, `PANEL_MAR`, `cache_file`, `cache_month_files` (`R/cache.R`); `draw_map`, `draw_colorbar` (`R/plot_map.R`; the year page calls `draw_colorbar` once in its own layout cell); `draw_info`; `map_info_lines` (its first line is the exposure line of E3); `month_name`, `month_short`, `fmt_n`; `notes_lines`. `footer_ui()` stays as it is; a test keeps it and `provenance_line()` on the same facts.

### 4.3 What the user gets

| request | download | name |
|---|---|---|
| one month, map | one image, 2400 x 2140 plus the strip at 300 dpi | `redtide_map_201809.png` |
| one month, dashboard | one image, the portrait page with the reports row | `redtide_dashboard_201809.tif` |
| a range of months | a zip of the images and `README.txt` | `redtide_map_201801-201812_png.zip` |
| year pages | one PDF, a page per year and the attribution page | `redtide_maps_2018-2019.pdf` |
| animation (stage 2) | one GIF | `redtide_201801-201812.gif` |

The year page: `layout()` of 4 x 3 maps in calendar order and a thirteenth cell for the one color bar; the product and the year as the page title; each map titled by its month with the exposure line of the count box; months without a map print "no map"; the provenance line at the foot.

### 4.4 The dialog

- Inputs: what (map, dashboard, year pages; animation in stage 2); the months (the month shown, or a range by year and month selects); the format and the resolution; for year pages a first and last year. One summary line says what will be downloaded or why it cannot be.
- The request is a pure reactive of the inputs through `export_spec()`. No server-side update of an input drives state, so no echo guard is needed.
- One `downloadButton`, shown by a `conditionalPanel` on a validity output. Its handler calls `export_run()` under `withProgress()`. An error is shown as a notification before it fails the download.
- Shiny mechanics to respect, read in the installed shiny 1.12 source by the design agent: the button's id needs `session$ns()` or it stays disabled; the download output is suspended while hidden, so `outputOptions(suspendWhenHidden = FALSE)` follows its assignment; the modal stops only Escape, hence the `keys.js` guard.
- A debug hook in the pattern of `WFS_PORTAL_PROFILE`: `WFS_PORTAL_OPEN=export` opens the dialog at session start, so headless Chrome can screenshot it and dump its DOM.

## 5. Steps and checkpoints

Branch `2-export-visualizations` in `C:/Repos/WFS-FEM/WFS-Portal`. Each checkpoint pauses with evidence; commits follow Holden's word, split by type, messages ending "(issue #2 ...)".

| step | what | checkpoint and evidence | commits |
|---|---|---|---|
| 0 | `git pull` on main (the bot commits there twice a week), the branch, the docs folder with this plan, the draft PR, the memory file for #2 | the folder; the PR link | docs |
| 1 | Images: `R/provenance.R`, `R/plot_export.R` (footer, map), `R/export.R` (image and zip), the dashboard's two arguments, the credit field, `scripts/export.R`, tests | **A**: map and dashboard for 2018-09, 2005-10, 1990-09, 2026-10 as PNG under `figures/`; one TIFF and one JPG; a 12-month zip's listing and README; the wording of the provenance line and the credit; times and sizes; the key unchanged and the cached panels byte-identical | feat, test, docs |
| 2 | Year pages: `draw_year_page()`, the PDF in `export_run()`, tests | **B**: the PDF for 2005, 2018 and 2026 (pages shown as PNG) and for the whole record; time and size | feat, test, docs |
| 3 | The dialog: `R/mod_export.R`, `keys.js`, the css, the presets, the package check, tests | **C**: the dialog's screenshot and DOM from headless Chrome (the download link enabled, the console clean), the progress bar during a 120-month zip, then Holden's click-through of every download | feat, test, config |
| 4 | Docs: README, the issue README with the numbers of the tests and tables, the checklist; PR ready | **D**: Holden reviews (a) and (b); he merges now or after step 5 | docs |
| 5 | GIF: measurements of gifski and of magick (time, memory, size) and of the two ways to carry provenance (a closing credits frame; a strip composited under every frame); Holden decides E4; then the code, the dialog option, tests, samples | **E**: the measurement table, then two sample GIFs with times and sizes | feat, test, docs |

## 6. Verification

- `testthat::test_dir("tests/testthat")` green, the count reported (447 before).
- New unit tests on the fixture product: `provenance_line()` carries the four facts and agrees with the footer; `attribution_text()` on the real file (two paragraphs, no markdown marks); `export_spec()` (names, reversed and out-of-record ranges, the caps); each format's signature bytes and the PNG pixel size, for the map and the dashboard with and without the reports row; the zip's listing (the images and `README.txt`) through `zip::zip_list()`; the PDF's page count (years plus one); `draw_dashboard()` with its defaults unchanged.
- `shiny::testServer` on `mod_export_server`: a single month returns the named image; a range returns the zip; a request over the cap gives its message and no file; year pages return the PDF. The page test finds the Export button.
- The cache: the product key is still `cee56863`; `scripts/prerender.R redtide` reports 502 months up to date; the md5 of the cached files is unchanged after the exports (nothing writes under `cache/`).
- The browser: the app on a free port in headless Chrome (the recipe of #1), the page and the dialog (through `WFS_PORTAL_OPEN=export`) screenshotted, the DOM and the console read. Real downloads are Holden's, recorded in `checklist.md`.
- The command line: `scripts/export.R` reproduces every sample under `figures/`.

## 7. Parked notes

- A background process for the rendering (`shiny::ExtendedTask`, or the job in slices with "prepare, then download") once a host is chosen and exports are shared; the export functions already take a progress callback and work month by month.
- The data downloads of #3 as a second tab of the same dialog; its month-range inputs can become a small shared module then.
- Sample points on an exported map; switches for the count box and the title; vector single maps; exports of the samples and series panels; a landscape dashboard page that mirrors the screen.
- Folding `render_png()` into `render_image()` at the next `PLOT_VERSION` bump.
- Still open from #1: the attribution wording to confirm with FWC-FWRI and USF, and the funding line, before a public deploy. (19 Nov 2026: Holden gave the funding line and the footer wording at checkpoint A, and is rewording the footer and the closing page of the PDF.)
- The color scheme or schemes of the maps (Holden, 19 Nov 2026): he wants to return to adjusting them, after this issue or in another session. A palette is a fact of the bundle, changed at the source in RedTideMaps and fetched here (the pattern of RedTideMaps #25 and WFS-Portal #8); the cache re-keys and every export follows.

## 8. Working rules for this issue

- Commands run from `/c/Repos/WFS-FEM/WFS-Portal`; Rscript by its full path (`/c/Program Files/R/R-4.5.1/bin/x64/Rscript.exe`); R files written with the Write tool; never python.
- `WFS-Portal.Rproj` and `.Rbuildignore` in the working tree are Holden's and are never committed.
- Holden runs the app from the same working tree, so edits reach him on restart.
- American English; cell counts as 10k, 100k, 1M cells/L.
