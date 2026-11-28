# DataPortal #19: the Dashboard's regional view (the region tools of the Data Export page on the Dashboard)

Plan of 27 Nov 2026, approved by Holden that day. His four answers are recorded as D1 to D4; the routine calls R1 to R14 change on his word. Copied here at step 0 from the approved plan file; what the steps change in it is recorded in this folder's README, under each step's "Changes to the plan".

## 1. Context

Issue #3 gave the Data Export page a choice of a region (the whole domain, a bounding box typed or drawn, a free region made with a lasso or a brush) and the downloads of that region. The Dashboard still shows the whole domain only. Issue #19 brings the choice to the Dashboard: the user sets a region, the map marks it, and the numbers, the time series and the panels become the region's.

Two conditions bound the work, and every step is checked against both:

1. With the whole domain chosen, the Dashboard is what it is today: the same messages, the same cached images, the same speed. Nothing in the pre-render cache's images or keys changes (`42c21f97`, `3d4bbc34`).
2. What the Dashboard says of a region equals the monthly table of the same region's download.

The Dashboard is fast because it draws nothing per month: every panel is a pre-rendered PNG swapped by a message. The design keeps that for everything that moves with the months (the map, the count box, the key information, the line on the series) and draws for a region only what cannot be had otherwise (its series once, its three panels when the month rests).

Branch: `19-update-dashboard-with-regional-tools`, on GitHub at `0c7e2b5` (the tip of `main`); not yet fetched here.

## 2. What exists (read on `main` at `0c7e2b5`)

- **The region and its numbers.** `region_resolve()` (`R/region.R`) judges a region and names its cells, with every refusal. `monthly_table()` (`R/data_tables.R`) gives a region's numbers for any months; it holds every column the Dashboard needs: the count box (`exposure`, `n_pos`, the five classes), the areas at or above 10k, 100k and 1M, the maximum, the samples' counts, and the four series metrics of the style (`exposure`, `n_ge10k`, `km2_ge10k`, `n_gt1M`). It lacks only `yrmo`, which the regional view adds.
- **The plot functions take their data**: `draw_bands()`, `draw_dist()`, `draw_samples()`, `draw_series()` draw a region's row, cells and samples as they draw the whole domain's. None needs a change, so `PLOT_VERSION` stays.
- **The browser scripts** find a map by its wrapper (`.data-map[data-prefix]`) and the inputs by that prefix. Three places are tied to the Data Export page and are corrected in step 2: `www/region.js` creates the readout line after the overlay's parent on the first message; `www/draw.js` keeps the Undo pile on a map's wrapper and takes the first wrapper it finds; both take the overlay's box for the image's.
- **The Dashboard's map** is an `<img>` fitted in its grid cell (`object-fit: contain`, top center), so the picture is smaller than its element. In the landscape layout the image's own shape sets the height of the rows, so its CSS must not be touched.
- **Costs** (25 Nov 2026, the real bundle): a region's table for the 502 months in 0.04 to 0.19 s; its series in 30 to 60 ms; a month's class histogram 10 ms, value histogram 11 ms, samples panel 38 ms.
- **Tests**: 2,749 assertions, 0 failed. Modules are tested on `shiny::testServer`, messages through `send_panel()`, the scripts as text, the browser with driver pages in headless Chrome.

## 3. Decisions

**Holden's answers to the plan's questions**

| | decision |
|---|---|
| D1 | One region for the app. Its controls move to the sidebar, under the month control; the Dashboard and the Data Export page both use it. The Data Export form loses its own Region block; its downloads stay the same files. |
| D2 | The region's count box is an HTML box on the map, in the place of the image's own box, with the region's numbers and a label that names it. The map image is never redrawn. |
| D3 | The class histogram, the value histogram and the samples panel are drawn for the region when the month settles: nothing is drawn while the months run, the three panels are dimmed meanwhile, and they are drawn about a quarter of a second after the month stops. |
| D4 | The map zoomed to the region and a region's figures in the Export Maps dialog are parked, each for an issue of its own. |

**Routine calls (they change on his word)**

- R1. The Region block sits in the sidebar between "Jump to year" and "Time series": the three choices on one row, the fields of a box or the tools of a free region under them, one line that states the region (its cells and area, a note, or the refusal in red), and the rules of a region in a line that unfolds, so the sidebar stays short.
- R2. A box is a box, also when it spans the whole grid: the Dashboard then shows the box's numbers, so the page and the download always agree. A region that is refused (nothing drawn yet, land alone) leaves the whole domain's panels in place and says why.
- R3. With a box or a free region the Dashboard's map shows what the Data Export map shows: the veil, the dashed box or outline, the lines of longitude and latitude. The line that reads the pointer's position is a line of the sidebar's block.
- R4. Key information for a region, eight lines: the region with its cells and km2; the maximum cell, the areas above 10k, 100k and 1M and the exposure rank, each of the region (the rank within the region's own record); then the clipping method and the nearshore hull fill, marked as the whole map's.
- R5. The count box on the map is headed "In the box" or "In the free region". It is hidden for the whole domain, a refused region and a month the product lacks.
- R6. The region's series keeps the look of the Dashboard's series (the eras shaded, the same size), titled with the metric and the region ("Total exposure in the box 83.5W to 82W, 26.5N to 28N"). The title is built in code, as on the Data Export page; the style file does not change.
- R7. The three panels drawn for a region say so in their titles ("Region: ..."); the class histogram's axis is fixed over the region's own record; the samples panel carries the region's outline. The wording is settled on the pictures of checkpoint E.
- R8. "Settles" means: the month has not changed for 250 ms and the play is off. The play's state comes from the browser (three lines in `www/keys.js`), so the panels stay dimmed at all three play speeds; without it the slow speed, a month every half second, would draw and dim twice a second. The 250 ms is a setting of the preset.
- R9. A frame drawn for a region is kept for the session, so a month seen before shows at once and is not dimmed. Frames live in a folder of the session under `tempdir()`, never in `cache/` (the host's app folder may be read-only), and go when the session ends.
- R10. Unchanged for a region: the thumbnails, the red tide reports (statewide), the map's hover, the preload.
- R11. The regional work is done only while the Dashboard shows: a stroke on the Data Export page costs what it costs today.
- R12. While a region is chosen, the Export Maps dialog says in one line that its figures show the whole domain.
- R13. The rectangle of the image's count box is written by the pre-render into `map_geometry.json`, measured where the PNGs are made (font metrics differ between machines). No PNG and no key changes; a cache built before this issue is measured at the app's start, with a margin.
- R14. `WFS_PORTAL_OPEN=region:box:<w>,<e>,<s>,<n>` and `region:cells:<w>,<e>,<s>,<n>` open the Dashboard on a region for the headless checks; `data:box` and `data:cells` keep working.

## 4. Design

### 4.1 What the user gets

In the sidebar, under the month: **Region**, with the whole domain, a box (typed, or dragged on either map) or a free region (lasso or brush on either map, Add or Erase, Undo, Clear). On the Dashboard with a region chosen: the map veiled outside the region, with its outline; the region's count box in place of the map's; the key information of the region; the series of the region for the metric chosen, still a slider with its hover; and the two histograms and the samples panel of the region once the month rests. On the Data Export page the same region is the download's. Stepping and playing move the map, the count box, the key information and the line on the series at today's pace, with no drawing.

### 4.2 The region as a module (`R/mod_region.R`, new)

- `mod_region_ui(id, product)`: the block of R1; the tags move out of `mod_data_ui()` with their input names (`region`, `west`, `east`, `south`, `north`, `tool`, `brush`, `stroke`, `cells`), so the scripts need only the new prefix (`redtide-region-`).
- `region_of_inputs(input, n)`: the region the inputs describe (the three branches now inside `data_request()`).
- `region_overlay_message(product, given, rr, plot_region, target)`: today's `region_message()`, which stays as a wrapper so its tests hold.
- `mod_region_server(id, product)` returns `list(given, resolved, prefix)` and writes the status line. The server still sets no input.
- `R/mod_data.R`: `mod_data_server(..., region)` takes the module's reactives; `data_request()` gains the argument `region`, defaulting to `region_of_inputs(input, ...)`, so its pure tests stay as they are; the form shows one line that names the region and points to the sidebar. `export_spec_data()` already accepts a resolved region, so names and files are the same.

### 4.3 The region on the Dashboard's map

- `R/mod_product.R`: `.dash-map` becomes a map wrapper (`data-map`, `data-prefix`, the image's width and height from `style$sizes$main`, the id of its readout) and gains one child, an overlay box that holds the `<svg>` overlay, the layer of the graticule's numbers and the count box. The `<img>` and its CSS are not touched.
- `www/regionview.js` (new, about 40 lines): keeps the overlay box equal to the rectangle the image paints (the arithmetic of `painted()` in `www/hover.js`, from the style's 1200 by 1070 and not the image's natural size, which is 1 by 1 before the first load), on a `ResizeObserver`; sets the size of one image pixel as a CSS variable, from which the count box takes its text size.
- `www/region.js`: the readout is the one the wrapper names, else the wrapper's next sibling as today. `www/draw.js`: the Undo pile lives on the `cells` field, so two maps share it; a region control that holds the focus is left when a stroke starts or a choice is clicked with the mouse, so the arrow keys step the months and not the radio buttons.
- Each page sends its own overlay message from the shared region. The Dashboard sends none until a region other than the whole domain is chosen, so a session that never chooses one sends exactly today's messages.

### 4.4 The regional view (`R/region_view.R`, new)

`region_view(product, rr)` is NULL for the whole domain and a refused region; else, once per region: `monthly_table()` over the viewer months with `yrmo`, the top of the class histogram's axis, the region's samples indexed by month (`region_samples()` scans all 181,411 samples, so it runs once, not per month), the label. An error falls back to the whole domain with a notification. From it, with no drawing:

- **the count box** (D2): `map_info_lines()` of the region's row, sent per month in a small message and shown in the overlay box over the image's own box. `measure_info_box()` (`R/cache.R`, beside `measure_map_region()`) repeats the `legend()` call of `draw_map()` without plotting, for every month, and keeps the largest rectangle (R13).
- **the key information** (R4): `info_lines_redtide(row, product, view = NULL)`; `mod_info_server()` passes the view only when there is one, so the whole domain's call is today's call.
- **the series' hover tips**, from the table's column.

### 4.5 The series

`mod_series_server(..., view)`: for a region, `draw_series()` draws the region's table once per region and metric into the session's folder, with the summary and the months cut to the viewer months as `draw_region_series()` does; the geometry is the one `draw_series()` returns; the existing `portal-series` message carries the image, the geometry and the tips. The month line stays the CSS line, the click and the drag stay `www/series.js`.

### 4.6 The three panels (D3)

- **Drawing.** `draw_region_panel(product, view, kind, month)` composes `draw_bands()`, `draw_dist()` (the values outside the region set to NA) and `draw_samples()` with the region's row and samples, then `draw_region_outline()` on the samples panel. Sizes and margins are the cache's.
- **Store.** One resource path, registered once in `app.R` on a folder under `tempdir()`; inside it a folder per session token and per region (`r1`, `r2`, ...). A region's folder is deleted one change late, so a message already sent cannot point at a missing file; the session's folder goes at the session's end. (A prefix per session would leak: `shiny::removeResourcePath()` does not remove it from the running server.) The value histogram's frames carry the palette's key.
- **Pace.** At the panels' pace (the 100 ms throttle of today), with a region on: a panel whose frame exists gets its URL; one whose frame is missing is marked as waiting and dimmed, keeping its last picture. One drawer, at a lower priority, draws the missing frames of the month when it settles (R8) and sends them; the dimming goes when the new image has loaded. It is also triggered by a new region, the palette, the play stopping and the Dashboard coming back into view.
- `www/panels.js`: the `portal-img` handler learns one optional field, `wait`; a message without it does what it does today.

### 4.7 Files

| file | change |
|---|---|
| `R/mod_region.R` (new) | the block, the region from the inputs, the overlay message, the module |
| `R/region_view.R` (new) | the view, the count-box message, the series and frame drawing, the session's store, the outline |
| `www/regionview.js` (new) | the fitted overlay box, the count box |
| `R/mod_data.R` | loses the Region block and reads the shared region |
| `R/mod_product.R`, `R/app_ui.R`, `R/app_server.R`, `app.R` | the sidebar block, the map wrapper, the wiring, the page shown and the play state, the resource path, the draw times under `WFS_PORTAL_PROFILE` |
| `R/mod_map.R`, `R/mod_info.R`, `R/mod_series.R`, `R/summary.R` | an optional `view`; without it the code path of today |
| `R/cache.R` | `measure_info_box()` and its field in `map_geometry.json` |
| `R/mod_export.R` | the one line of R12, shown only with a region |
| `www/region.js`, `www/draw.js`, `www/panels.js`, `www/keys.js`, `www/portal.css` | as in 4.3, 4.6 and R8; the stylesheet only gains rules |
| `tests/testthat/` | new `test-region-module.R`, `test-region-view.R`, `test-dashboard-region.R`, `test-domain-baseline.R` with its stored message log; `test-data-page.R` edited where the block moved |
| `docs/issue19_dashboard-region/` | README, checklist, plan, figures, `dashboard_accuracy_issue19.R`; `hoard/` gitignored |
| `README.md`, `docs/issue3_part3-data-portal/README.md` | the regional view; the ending of #3 |

**Not changed.** `R/region.R`, `R/data_tables.R`, `R/export_data.R`, `R/data_grids.R`, `R/export.R`, `R/plot_*.R`, `R/style.R`, `PLOT_VERSION`, `config/style/redtide.json`, every PNG of the cache and its two keys, `R/mod_thumbs.R`, `R/mod_notes.R`, `R/mod_month.R`, `www/hover.js`, `www/series.js`, `www/preload.js`, `www/range.js`, `scripts/export.R`, `tests/testthat/test-export.R`, `test-export-data.R`, the fixture bundle and its maker.

## 5. Steps and checkpoints

Each checkpoint pauses with evidence (under `hoard/checkpoint_<X>/`); commits follow Holden's word, split by type, messages ending "(issue #19, step N)". While a checkpoint waits, work goes on in files the waiting step does not touch.

| step | what | checkpoint and evidence | commits |
|---|---|---|---|
| 0 | Fetch and switch to the branch. The folder `docs/issue19_dashboard-region/` with this plan. The ending of #3 in its README (the docs commit `68caf07` of step 7; checkpoint G: "Please merge and delete the branch", merged as `0c7e2b5` on 25 Nov 2026). The baseline of the whole domain: the suite's count; the message log of a scripted session, stored as a test; the Dashboard's geometry and pictures at 1100 by 800, 1500 by 1100 and 1900 by 1200; the cache's listing; the flush times of a play at 10 months a second. A draft pull request. | with A | docs, test |
| 1 | The region as a module in the sidebar; the Data Export page reads it. First the functions inside `R/mod_data.R` with no id changed and no test edited, then the move. | A: the sidebar at the three sizes with each choice; the Data Export page without its block; the four driver pages of #3 on the new ids with the same cells and the same download files; the Dashboard's geometry equal to the baseline | feat, test, docs |
| 2 | The region on the Dashboard's map: the fitted overlay, drawing with the three tools, the status line, the scripts made safe for two maps. | B: the overlay on the painted image within half a pixel at the three sizes, in the landscape and the portrait layout and after the sidebar is folded; the same strokes on both maps giving the same cells; Undo after a stroke on each map; the hover and the series drag as before; the arrows after a click on a choice | feat, test, docs |
| 3 | The region's numbers: the regional view, the count box on the map, the key information. | C: pictures at the three sizes; no text of the image's own box showing beside the HTML box; every number equal to `monthly_table()`; the flush times of a play with a region against the baseline | feat, test, docs |
| 4 | The region's series for each metric. | D: pictures; the line on the month, the hover and the pick; the time of a metric change | feat, test, docs |
| 5 | The three panels of the region, drawn when the month settles. | E: pictures; a play at each speed with the panels dimmed and nothing drawn; the panels arriving after the stop, with the draw times; a month seen before shown at once; a palette change drawing the value histogram alone; back to the whole domain equal to the baseline | feat, test, docs |
| 6 | The checks of section 6 at the final code: the accuracy script, the whole domain's proofs, the timings, the list of what stays Holden's to click. | F: the script's output; the proofs; the timing table | test, docs |
| 7 | The root README, this folder's README and checklist, the figures; the pull request ready. | G: Holden's review; who merges and deletes the branch (a merge commit) | docs |

## 6. Verification

- **The suite**: `testthat::test_dir("tests/testthat")` green at every step, the count reported (2,749 before); the dataset's 337 unchanged; one suite at a time.
- **The whole domain is unchanged**, repeated at every checkpoint: the stored message log of the scripted session (start, month changes, the palette, a metric, a thumbnail) reproduced exactly; the geometry of `.dash` and of every panel at the three sizes equal to the baseline; `scripts/prerender.R redtide` reporting 0 months rendered and 502 up to date, every PNG of the cache with its bytes of before, and `map_geometry.json` differing by the one new field; the files listed as not changed not differing from `main`; `www/portal.css` with no line removed from the Dashboard's rules.
- **The Dashboard's numbers equal the download's** (`dashboard_accuracy_issue19.R`, in the manner of `data_accuracy_issue3.R`): for the test box (231 cells), a free region and the four quadrants, the download made by `scripts/export.R`, its monthly CSV read in base R, and the count-box lines, the key-information lines and the series' values rebuilt from it and compared with the Dashboard's for every month. On `testServer`, the same strings from the module's messages. In the browser, the texts of the count box and the key information read off the page for some months.
- **Speed**: with `WFS_PORTAL_PROFILE=1`, the flush of a month change with the whole domain against the baseline, and with a region (no drawing in it); the draws at the settle printed apart.
- **Module tests** (`testServer`, the mock clock): a box set through the region's inputs; a month change marks the three panels as waiting and draws nothing; 250 ms later the frames are sent; the play on, nothing drawn; a month seen before sent at once; the palette changed, the value histogram alone drawn; three regions in a burst leaving the last; back to the whole domain, the log of the baseline; the session's folder gone when it ends.
- **The browser** (headless Chrome, driver pages in `hoard/browser_check/`, the recipes of #3): the items of checkpoints A to E. Real clicks, a finger on a tablet and the look of the pictures stay Holden's.

## 7. Parked

- The map zoomed to the region; a region's figures in the Export Maps dialog (D4).
- One region across several products on the same grid: with Ecospace each product's block is its own for now.
- Drawing the region's frames ahead of the play, should the panels be wanted during play later.
- The region on the thumbnails; hiding the Dashboard's controls of the sidebar on the Data Export page.
- A finger cannot scroll the page on the map while a box or a free region is chosen (as on the Data Export page), and on a narrow screen the tools are in a sidebar that folds away.

## 8. Working rules for this issue

- Commands run from `/c/Repos/WFS-FEM/DataPortal`; Rscript by its full path; R snippets through a PowerShell here-string; files edited with the Edit and Write tools; never python.
- `DataPortal.Rproj` and `.Rbuildignore` are Holden's and are never staged; commits by explicit paths, the message from a file with `git commit -F`.
- Every number in the README and the checklist comes from a test, a table or a script that was run.
- Pull requests merge with merge commits, never squash; Holden is asked who merges.
- The monthly update stays off this branch unless Holden asks.
- American English; cell counts as 10k, 100k, 1M cells/L.
