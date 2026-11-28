# Issue #19: the Dashboard's regional view

The region tools of the Data Export page on the Dashboard: the user chooses the whole domain, a bounding box or a free region once, in the sidebar, and the Dashboard shows that region (the map marks it; the count box, the key information, the time series and the panels are the region's), while the Data Export page downloads it. A sub-issue of #3 (the data portal), after the viewer (#1) and the figure exports (#2, #15). Issue [#19](https://github.com/WFS-FEM/DataPortal/issues/19), branch `19-update-dashboard-with-regional-tools`, November 2026. The plan, with Holden's decisions (D1 to D4) and the routine calls (R1 to R14), is `issue19-dashboard-region-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the baseline of the whole domain (the suite, the stored message log, the Dashboard's geometry and pictures, the cache's listing, the flush times of a play), the ending of #3 in its folder | with A | 6923e18 (test); the docs with step 1's |
| 1 | the region as a module in the sidebar; the Data Export page reads it | A (put to Holden on 27 Nov 2026; his word to commit on 28 Nov, with B's): the block in its three states at three sizes; the four driver pages of #3 on the new ids, with the cells and the downloads of #3; the whole domain's Dashboard unchanged in its messages, its geometry and, pixel for pixel, its pictures; the play as fast | e830029 (feat), 3fc4147 (test), 46dc73c (docs) |
| 2 | the region on the Dashboard's map: the fitted overlay with the veil, the box or the outline and the graticule, drawing with the three tools, the scripts made safe for two maps, the arrow keys after a click on a choice | B (with Holden, 28 Nov 2026): the overlay on the picture at three sizes, in both layouts, with the sidebar folded and after a resize; a region chosen and drawn on the Dashboard's map with a mouse and a finger; the same lasso on the two maps giving the same cells, and Undo across them; the hover, the series and the keys as before; the driver pages of #3 again; the whole domain's Dashboard unchanged | |
| 3 | the region's numbers: the regional view, the count box on the map, the key information | C | |
| 4 | the region's series for each metric | D | |
| 5 | the three panels of the region, drawn when the month settles | E | |
| 6 | the checks at the final code: the Dashboard's numbers against the download's, the whole domain unchanged, the timings | F | |
| 7 | the root README, this folder's results, the checklist, the figures; the pull request ready | G | |

## Files

| File | What |
|---|---|
| `issue19-dashboard-region-plan.md` | the plan as approved on 27 Nov 2026 |
| `checklist.md` | the verification of the plan's section 6, filled in as the steps complete |
| `figures/` | the pictures of the checkpoints; `step1_sidebar_box_1500x1100.png` and `step1_data_free_1500x1100.png`: the Region block of the sidebar with a box, on the Dashboard, and with a free region, on the Data Export page (step 1, when the Dashboard's map did not yet show the region); `step2_dashboard_box_1500x1100.png` and `step2_dashboard_free_1500x1100.png`: the Dashboard with a box and with a free region on its map |
| `hoard/` | local copies (gitignored): the evidence of each checkpoint under `hoard/checkpoint_<X>/`, and under `hoard/browser_check/` the driver pages, the runners and the logs of the checks in headless Chrome (the geometry and the play of the Dashboard, the pictures of the opening states, the four driver pages of #3 with the region's new ids, and from step 2 `fit_check.html`, the overlay against the picture, and `dash_region.html`, a region chosen and drawn on the Dashboard's map) |

## Results

The sections are in the order of the work.

### Step 0: the baseline and the decisions (27 Nov 2026)

**The branch.** `19-update-dashboard-with-regional-tools`, fetched at `0c7e2b5`, the merge of #3 and the tip of `main` when Holden created it. `main` has since moved by one automated commit, `78a7460` (the snapshot of the reports dataset of 26 Nov 2026: four raw files under `datasets/redtide_reports/raw/`, nothing the app reads); it joins this branch when the pull request merges.

**Holden's decisions (plan mode, 27 Nov 2026).** One region for the app, chosen in the sidebar and used by the Dashboard and the Data Export page (D1). The region's count box as an HTML box on the map, in the place of the image's own (D2). The class histogram, the value histogram and the samples panel drawn for the region when the month settles, dimmed while the months run (D3). The map zoomed to the region and a region's figures in the Export Maps dialog parked (D4). The routine calls R1 to R14 are in the plan, section 3.

**The baseline of the suites**, at `0c7e2b5` before any change: `testthat::test_dir("tests/testthat")`, 2,749 assertions, 0 failed, 0 skipped, in 43 s; the dataset's suite from `datasets/redtide_reports/`, 337 assertions, 0 failed, in 5 s.

**The baseline of the whole domain.** The first condition of the plan is that a session that chooses no region gets the Dashboard of before this issue. Five records of that Dashboard were taken from the untouched code; each is taken again at every checkpoint and compared.

| record | what it holds | at step 0 |
|---|---|---|
| the messages (`tests/testthat/test-domain-baseline.R`, `fixtures/domain_baseline/messages.txt`) | every message the product module sends to the browser in a scripted session of eleven acts on the fixture (the start, two month changes, the preload, the palette, a metric, a pick, a thumbnail, a month the product lacks), with the key information after each act | 90 lines; the test compares a new run with them act by act (24 assertions with the tags of the panels' images) |
| the geometry (`hoard/browser_check/dash_geometry.html`) | in headless Chrome 158, the rectangles of the page, the sidebar, the Dashboard's grid and every panel, and the rectangle each image paints inside its element, at three sizes of the window and with the sidebar folded | four logs of 32 lines under `hoard/checkpoint_0/`; no console line |
| the pictures | the Dashboard as it opens, at the three sizes | `hoard/checkpoint_0/dashboard_*.png` |
| the cache | every file of `cache/` with its bytes and its md5 | 4,029 files, 4,022 of them PNG, 97,320,579 bytes; the newest of 25 Nov 2026 |
| the play (`hoard/browser_check/dash_play.html`, `WFS_PORTAL_PROFILE=1`) | the time of every month change's flush during 8 s of play from January 2017 | in the table below |

The stored messages are compared act by act, the messages of one act sorted, not line by line: within an act their order is the order in which shiny invalidates the observers of a value, the string order of ids that it counts up through the whole run (`Dependents$invalidate`), so the same session sends the same messages in another order once other tests have run before it. The first form of the test compared the lines in order, passed alone and failed in the suite, on a preload message that had changed places with the map's. The browser's handlers do not depend on that order: each message names its own element.

The windows of 1100 by 800, 1500 by 1100 and 1900 by 1200 give pages of 1082 by 704, 1482 by 1004 and 1882 by 1104. In each the page itself does not scroll: the sidebar and the main area scroll apart, so a longer sidebar cannot move the Dashboard. At 1500 by 1100 the sidebar's content is 855 px high in a sidebar of 948; at 1100 by 800 it is 876 in 648 and already scrolls. The map's element is 643.8 by 664.1 px at 1500 by 1100 and its picture 643.8 by 574.1: the overlay of step 2 has to follow the picture, not the element.

| play | flushes | median | 90% under | the longest | mean |
|---|---|---|---|---|---|
| fast, a month every 100 ms | 80 (February 2017 to September 2023) | 12 ms | 36 ms | 87 ms | 17.2 ms |
| normal, a month every 200 ms | 40 (February 2017 to May 2020) | 46 ms | 57 ms | 75 ms | 46.6 ms |

Both plays kept their pace: 80 months in 8.0 s and 40 months in 8.0 s. The flush of a month change is longer at the normal speed because the panels, which follow the month at most ten times a second, then update inside that same flush; at the fast speed their update falls into a flush of its own, which the profile does not time.

**The ending of #3**, which its merged branch could not carry, is recorded in `docs/issue3_part3-data-portal/README.md`: the docs commit of its step 7 (`68caf07`) in the table of the steps, and Holden's word at checkpoint G.

### Step 1: the region as a module, in the sidebar (27 Nov 2026)

**The code.**

- `R/mod_region.R` (new). `mod_region_ui()` is the Region block of the sidebar; `region_of_inputs()` the region its inputs describe; `region_overlay_message()` the message that draws a region over a map; `region_status_tag()` the line that states the region; `mod_region_server()` returns the region as given and as resolved, as two reactives, with the prefix of the block's inputs. The controls are those issue #3 built into the Data Export form, with the same input names (`region`, `west`, `east`, `south`, `north`, `tool`, `brush`, `stroke`, `cells`) under the namespace `<product>-region-`, so `www/draw.js` and `www/region.js` are not edited: a map's wrapper names the prefix, and the scripts find the inputs by it. The server still sets no input.
- `R/mod_data.R`. The form loses its Region block and says in one line that the region is chosen in the sidebar. `mod_data_server()` takes the region's reactives (`region =`; without them, the whole domain); `data_request()` gains the argument `region`, which defaults to the region the list of inputs itself describes, so its tests read as before; `region_message()` is now `region_overlay_message()` of those inputs. `data_page_state()` also reads `WFS_PORTAL_OPEN=region:box:...`, `region:cells` and `region:cells:...`, which set the region and leave the app on the Dashboard (R14, taken in this step because the block reads the opening state).
- `R/mod_product.R`. The block leads the product's controls in the sidebar, between "Jump to year" and "Time series"; the module of the region is created once per product and handed to the Data page.
- `www/portal.css` gains the block's rules, 41 lines; no line is removed or changed.

The work went in two moves. First the three functions alone, called by `R/mod_data.R`, with no id changed and no test edited: the 285 assertions of `test-data-page.R` passed as they stood. Then the move of the block.

**The block** (R1). The three choices are one row of buttons, "Whole domain", "Box" and "Free region", each with its wording of the Data Export page as its tooltip ("A bounding box: typed, or drawn on the map"). They are radio buttons as before, which the keyboard and `www/draw.js` use; the stylesheet shows them as buttons. A box has its four edges two to a row, each with its name beside it; a free region has the lasso and the brush and Add and Erase on one row, the brush's width under them, then Undo and Clear. Under a box or a free region one line states it ("231 grid cells in the box 83.5W to 82W, 26.5N to 28N, 17,577 km2"), with its notes, or says in red why it cannot be used; the whole domain has no line. The rules of a box and of a free region, in the sentences of the page of #3, are in a line that unfolds ("How a box is read").

![The Dashboard with a box chosen in the sidebar: at step 1 the panels are still the whole domain's](figures/step1_sidebar_box_1500x1100.png)

![The Data Export page with a free region chosen in the sidebar](figures/step1_data_free_1500x1100.png)

**The Data Export page reads the app's region: the checks of #3, run again.** The four driver pages of issue #3 were run in headless Chrome 158 against the page as it is now, with one change in each: the region's inputs are addressed as `#redtide-region-...` where they were `#redtide-data-...`. Each log was compared, line by line, with the log of #3's last run (25 Nov 2026).

| driver of #3 | its log | against the log of #3 |
|---|---|---|
| the whole page | 23 lines | the same but for one fetch time; the two downloads of 2018 fetched, 93,739 and 412,893 bytes, as then |
| the typed box | 40 lines | three lines differ: the hint, which is now the line that unfolds; a fetch time; and on the narrow page, where the map stands under the form, the box drawn 200 px higher (at 955.0 where it was at 1,155.2), the form being shorter by its Region block. The measurements are those of #3: the overlay within 0.015 px of the image, the box within 0.012 px of its place, none of the 5,148 cell centers on the wrong side of the veil; the download of the test box 86,273 bytes, as then |
| the drawn box | 31 lines | two lines differ: the choice's name and hint, and the download of the drawn box, 5,288 bytes where it was 5,289. The README of a download prints the day of the export, and the zip packs another day one byte shorter: the command line writes the same request in 5,288 bytes today |
| the free region | 36 lines | two lines differ: the choice's name and a fetch time. The strokes give the cells they gave (324 listed and 231 with data; 360, 359, 323 and 420 listed), Undo and Clear as then, land alone refused in red, the download 101,428 bytes |

The download of the free region fetched in the browser was compared with the command line's for the same 420 cells, file by file, as at step 6 of #3: the same 31 names; 29 files the same by size and checksum; the README and the NetCDF file 32 bytes longer from the command line, for the name of the file of cells it read. On `shiny::testServer` the page's download of a box equals, file by file, what `export_run_data()` writes for the same box (`test-region-module.R`), with the box set through the inputs of the sidebar's block.

**The whole domain is the Dashboard of before.** The five records of step 0, taken again at this step's code:

| record | against step 0 |
|---|---|
| the messages | the stored log reproduced, act by act (`test-domain-baseline.R`, 24 assertions) |
| the geometry | at each of the three sizes 3 of the 32 lines differ, all three of the sidebar: its content is 85.4 px taller (855.3 to 940.6 px at 1500 by 1100 and 1900 by 1200, 875.6 to 961.0 at 1100 by 800), and the Export Maps button and the keys hint stand that much lower. The 29 lines of the page, the Dashboard's grid, every panel and every painted image are the same to the hundredth of a pixel. With the sidebar folded, none of the 32 lines differs |
| the pictures | at the three sizes the main area, everything right of the sidebar, is identical pixel for pixel (`hoard/browser_check/compare_main_area.R`); the sidebar differs, by the block |
| the cache | the 4,029 files have the names, the bytes and the md5 of step 0 |
| the play | no difference beyond the spread from run to run: the table below |

At 1500 by 1100 the sidebar's content, 940.6 px, still fits its 948 px without scrolling while the whole domain is chosen; with a box or a free region the sidebar scrolls there. In a lower window it scrolls sooner than before, the keys hint leaving first.

The play was timed three times with the code of before (`0c7e2b5`, this step's files set aside for the runs) and three times with this step's code, 8 s from January 2017 each, in headless Chrome 158. Every play kept its pace: 80 months in 8.0 s at the fast speed, 40 at the normal.

| play | code | median flush of the three runs | mean | the longest |
|---|---|---|---|---|
| fast, a month every 100 ms | before | 13, 16, 17 ms | 18.2, 23.5, 30.2 ms | 120, 119, 169 ms |
| fast | step 1 | 14, 17, 20 ms | 20.7, 19.3, 29.5 ms | 96, 69, 99 ms |
| normal, a month every 200 ms | before | 49, 46, 52 ms | 52.7, 46.8, 55.8 ms | 97, 78, 96 ms |
| normal | step 1 | 55, 46, 48 ms | 57.3, 49.7, 50.6 ms | 135, 140, 151 ms |

The single runs of step 0 (medians of 12 and 46 ms) stand at the low end of these ranges: one run does not tell a step from the next, three do.

The one flush of 135 to 151 ms in each play of this step's code at the normal speed is a full collection of R's memory manager, not a cost of a month. A play of each code was repeated with `gcinfo(TRUE)`: with this step's code the fifth full collection of the process (level 2) fell inside the play, just before the flush of July 2018, the eighteenth of the play, which took 140 ms; with the code of before the fifth fell during the start of the app, the play had none, and its longest flush was 72 ms. The two processes had made the same five full collections by the end of the play, at other moments; the medians of those two plays were 47 and 50 ms.

**Checks.**

| check | result |
|---|---|
| the suite | 2,936 assertions, 0 failed, 0 skipped, in 42 s (2,749 before): `test-region-module.R`, new, 167; `test-domain-baseline.R`, new, 24; `test-data-page.R` 279 (285: the block's assertions moved to the new file, and the module is given its region); `test-modules.R` 133 (131); `test-export.R` not edited, 490 |
| the dataset's suite | 337, 0 failed, in 4 s |
| the files the plan lists as not changed | none differs from `main`. Nor do, at this step, `www/region.js`, `www/draw.js`, `www/panels.js`, `www/keys.js`, `R/mod_map.R`, `R/mod_info.R`, `R/mod_series.R`, `R/cache.R`, `R/app_ui.R`, `R/app_server.R` and `app.R` |
| `www/portal.css` | 41 lines added, none removed or changed |
| the cache | `scripts/prerender.R redtide`: 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and under `3d4bbc34` (1,507 files); after it the 4,022 PNG files have the md5 of step 0, and the two `cache_info.json`, the reports of that run with its date, are the only files that differ |
| the server sets no input | no `update*Input` in `R/mod_region.R` and `R/mod_data.R` (`test-region-module.R`); the page has no region input of its own |
| headless Chrome 158 | no console line in the pictures and the geometry runs; in the four drivers one, the browser's notice when the box's driver resizes the page, as in #3 |

**Three things that went wrong on the way**, each caught by a check and corrected:

- The first form of the baseline test compared the messages in order and failed in the suite: shiny does not fix the order of the messages within one act (step 0).
- A rule that hid the empty line of the block (`display: none` on the empty output) also hid it from shiny, which fills an output only while it shows: with a box chosen the line never came. The second set of pictures showed it; the rule now takes the margin of the empty line and no more, and the pictures were taken again.
- Two runs in headless Chrome overlapped once, the first still waiting for an app that had failed to start, and took each other's pictures. The runs now go one after the other, each started when the one before has ended.

**Changes to the plan.**

- R1: the three choices are a row of buttons, radio buttons under the stylesheet, with short names and the wording of #3 as tooltips. Three radio buttons with their names do not fit one row of the sidebar: the first two took 222 of its 266 px, and "Free region" went to a second row. As buttons the three fit the row.
- R1: the whole domain has no line of its own under the choices, so that the sidebar is no longer than it must be when no region is chosen.
- R14 was taken in this step, since the block reads the opening state.
- Section 6 of the plan compares the whole domain's messages "exactly"; they are compared act by act, the messages of an act sorted (step 0).
- Not yet: the readout of the pointer's position as a line of the block (R3) and the arrow keys after a click on a choice come with step 2, with the scripts.

**Checkpoint A.** Put to Holden on 27 Nov 2026: the block in the sidebar and its three states at the three sizes (`hoard/checkpoint_A/pages/`); the Data Export page without its own block; the checks above. The questions: the choices as a row of buttons, or as plain radio buttons on two rows; the short hints with the rules in a line that unfolds; the sidebar 85 px longer with the whole domain chosen. One thing known and left for step 2: a choice clicked with the mouse keeps the keyboard's focus, so the arrow keys then move among the three choices and not through the months, until something else is clicked.

**Holden's reply (28 Nov 2026)**, after trying the app: the region tools, the box and the two freehand tools, still work for the data export; on the Dashboard "nothing seems to happen when you set the bounding box or draw a region", to be assessed and diagnosed (step 2, below); the buttons "look good; well done on the design choice"; the short hints look good, with the line that unfolds for more; and one more thing for the look, the light gray lines of longitude and latitude with their numbers on the Dashboard's map, "like the map in the data export page" (step 2). The reply did not give the word to commit: the files of steps 0 and 1 as they stood at this checkpoint are kept in `hoard/checkpoint_A/tree/`, so the two steps can still be committed apart from step 2.

### Step 2: the region on the Dashboard's map (28 Nov 2026)

**What Holden saw at checkpoint A, and why.** With a box set or a region drawn, the Dashboard did nothing. Nothing was broken: at step 1 only the controls had moved to the sidebar, and the Dashboard's half was not built. Read in the code of step 1: the Dashboard's map was a bare image in its cell (`<div class="dash-map">`), without the class and the prefix by which `www/draw.js` finds a map and the region's inputs, so no stroke was taken there; it had no overlay, and `mod_product_server()` sent no `portal-region` message for it, so nothing was drawn; and no panel read the region. The Region block was there and stated the region, which made the Dashboard look as if it should answer. This step builds the map's half; the numbers follow at step 3, the series at step 4, the three panels at step 5, and until then those still show the whole domain.

**The code.**

- `R/mod_product.R`: `dash_map_ui()`, the Dashboard's map as a map of the region. Its cell of the grid is also a map's wrapper, as the Data Export page's is (class `data-map`): `data-prefix` names the region's inputs, `data-w` and `data-h` give the picture's shape (the style's 1200 by 1070), `data-readout` names the line of the sidebar that reads the pointer. After the image, which is not touched, comes one box, `map-fit`, with the overlay (`<svg id="<product>-map-overlay">`). In `mod_product_server()` one observer sends the region to that overlay with the message the Data Export page's map gets (`region_overlay_message()`).
- `www/regionview.js`, new, 49 lines: keeps the box on the rectangle the picture takes inside its element. The Dashboard's image is fitted in its cell (`object-fit: contain`, at the top center) and its shape sets the heights of the grid's rows, so its rules cannot be changed to make the element the picture's size; the script computes the rectangle from the wrapper's `data-w` and `data-h` and the image's own `object-position`, on a `ResizeObserver` of the cell and the image, and sets `--map-px`, the size on the screen of one pixel of the picture, for the text that step 3 lays over the map. It sends nothing to the server and takes no message.
- `www/region.js`: the numbers of the graticule go beside the overlay, in its box; the readout is the line the map's wrapper names, else the line under the map, made as before.
- `www/draw.js`: the pile that Undo takes from is kept on the field of the cells, not on a map, so two maps share it; the box under a drag is written to the map's readout; and the keyboard's focus is given back (below).
- `R/mod_region.R`: the readout's line in the block, shown with a box or a free region. `R/app_ui.R` loads the new script. `www/portal.css`: 11 lines added, none removed or changed (52 added against `main`).

**What the Dashboard's map shows** (R3; Holden, 28 Nov 2026). With a box or a free region, what the Data Export page's map shows: the veil over every cell the region does not hold, the box as typed or the outline of the free region, dashed, red when the region cannot be used, and the light gray lines of longitude and latitude at whole degrees with their numbers. With the whole domain nothing is laid over the map, as on the Data Export page, where the lines also come with a box or a free region. A drag on the map draws a box; the lasso and the brush make a free region; Undo and Clear are in the sidebar. The line of the block reads the longitude and the latitude under the pointer, and the box under a drag; it is not shown while the Data Export page is, whose map has its own line under it. The image's own count box, the whole domain's, shows through the veil until step 3 puts the region's in its place.

**The whole domain is sent nothing.** The Dashboard's overlay gets no message until a region other than the whole domain is chosen, so a session that never chooses one sends what it sent before this issue. After that it is told every region, the whole domain too (to be emptied), while the Dashboard shows; a region changed on the Data Export page reaches it on the way back, and the same message is never sent twice. A stroke on the Data Export page costs what it cost (R11).

**The keyboard.** A choice of the block made with a mouse or a finger no longer keeps the focus (the pointer went down in the block less than 0.7 s before the click), and a choice that holds the focus is left when a stroke starts on a map: the arrow keys step the months again. A choice reached with the keyboard keeps the focus and its arrows. The four fields of a box are not left at the start of a stroke, so a half-typed number is reported as in #3, at the release, when the drawn number replaces it.

**The overlay lies on the picture** (headless Chrome 158, `hoard/browser_check/fit_check.html`, the app opened on the test box). The driver computes the rectangle the image paints from the image's own natural size, apart from the script, and compares: the box of the overlay; the box of the region as drawn against where its four edges fall on the picture, through the plot region; a number of the graticule against its line; and `--map-px` against the picture's scale. Five runs, each in six states (as the page opens, the sidebar folded, open again, the window smaller, as before, the whole domain chosen), 30 states in all, the picture from 280 to 1,053 px wide:

| layout and window | the overlay's box off the picture, at most | the drawn box off its edges, at most |
|---|---|---|
| landscape, 1100 by 800 | 0.006 px | 0.002 px |
| landscape, 1500 by 1100 | 0.012 px | 0.011 px |
| landscape, 1900 by 1200 | 0.012 px | 0.012 px |
| portrait, 1500 by 1100 | 0.013 px | 0.006 px |
| portrait, 1000 by 1300 | 0.013 px | 0.006 px |

The numbers of the graticule stand within 0.01 px of their lines (11 numbers for 11 lines), and `--map-px` equals the picture's scale to the five decimals read. The plan asked for half a pixel.

In every layout the grid gives, the picture takes the cell's whole width and stands at its top left, so the centering of a picture fitted by its height was not met in those runs. One more run forced it: with the cell made 300 px high at 1500 by 1100, the picture, 336 px wide in a cell of 644, is centered, and the overlay's box is off it by 0.011 px; with the cell as before, by 0.005 px.

**A region chosen and drawn on the Dashboard's map** (headless Chrome 158, `hoard/browser_check/dash_region.html`, 51 lines at 1500 by 1100 and at 1100 by 800; the two logs differ in two lines, the size of a drag in pixels and the month under a press on the series). The driver chooses in the sidebar as a mouse does and draws with pointer events, a mouse and a finger:

| what | result |
|---|---|
| the whole domain | the map takes no stroke; the overlay has never been told a region and holds nothing; a drag reports nothing |
| "Box" clicked | one input reported; the map takes a stroke (the cursor a cross, a finger's drag kept from scrolling); the overlay shows the box of the grid's edges, 3,782 cells clear of the veil, 11 lines with 11 numbers |
| a drag from -83.42, 27.93 to -82.07, 26.57 (112 by 128 px) | nothing reported while the pointer is down; the rectangle under the pointer on whole cells, and in the sidebar's line "West -83.5, east -82, south 26.5, north 28 (18 by 18 cells)"; at the release the four fields, reported once; "231 grid cells in the box 83.5W to 82W, 26.5N to 28N, 17,577 km2"; 231 cells clear of the veil, 231 counted by the driver from the fields |
| the pointer at -83, 27 | the sidebar's line reads "Longitude -83.00, latitude 27.00", and its hint again off the map |
| a finger, from -84.03, 27.31 to -83.26, 26.88 | the fields -84.0834, -83.25, 26.8333, 27.3334, the numbers #3's page gave for the same drag; 60 cells, 4,570 km2 |
| the Data Export page | its map shows the same box. A box drawn there is not sent to the Dashboard's map while that page shows (its overlay still holds the box of before) and is on it at the return |
| "Free region", the lasso on the Dashboard's map around the test box | nothing reported before the release, one input at it (5,148 characters); 324 cells listed, 231 with data, as #3's page gave for the same lasso; the outline of 324 cells, 231 clear of the veil |
| the brush on the Data Export page's map, then Undo three times | 36 cells added (360 listed); Undo: the field is the lasso's again, character for character; Undo again: the lasso made on the Dashboard's map is taken back, the region empty and refused in red; a third: nothing to report |
| the same lasso on the Data Export page's map | the field equal to the one after the lasso on the Dashboard's map, character for character |
| Erase, a lasso by a finger on the Dashboard's map; Undo | 42 cells taken (282 listed, 190 with data); Undo: 324 again |
| Clear, then "Whole domain" | the region empty; then the overlay emptied (no shape, no number), the map takes no stroke, a drag reports nothing |

**The hover, the series and the keys.** With the box drawn the map's hover gives what it gave with the whole domain at the same place in the same month ("Red tide: 0 cells/L"; "Land / NA" over land). A press on the middle of the series takes the month there (October 2026 to July 2005) with the region kept on the map. After "Box" is clicked the focus is on the page itself and the left arrow steps a month (October to September 2026); the focus is on the page itself too after "Free region" clicked with the button held a second, after "Brush" and after "Whole domain". With the choice reached by the keyboard the arrow is the choice's and the month stays; a stroke on the map then takes the focus from it. Headless Chrome sends the events a script makes, not a hand's: the arrow keys after a real click are Holden's to try.

**The checks of #3, run again** on the scripts as edited. The four driver pages give the logs of checkpoint A line for line (23, 40, 31 and 36 lines) apart from the fetch times and one byte: the downloads are 93,739, 412,893, 86,273 and 101,428 bytes as then, and the drawn box's is 5,289 where it was 5,288 the day before, for the day in its README; the command line writes 5,289 for that box today. The free region's download against the command line's for the same 420 cells: 29 of 31 files the same by size and checksum, the README and the NetCDF file 32 bytes longer from the command line, as before.

**The whole domain is the Dashboard of before.**

| record | result |
|---|---|
| the messages | the stored log of step 0 reproduced, act by act (`test-domain-baseline.R`, 24 assertions, not edited): the Dashboard's overlay is sent nothing |
| the geometry | 1 of the 32 lines differs from step 1's at each of the three sizes and with the sidebar folded: the line that lists what the map's cell holds, the image and now the box of the overlay. The page, the grid, every panel and every painted image are where they were to the hundredth of a pixel. Against step 0 the three lines of the sidebar differ besides, as at step 1 |
| the pictures | at the three sizes identical to step 1's pixel for pixel, the sidebar included; identical to step 0's in the main area |
| the cache | `scripts/prerender.R redtide`: 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and `3d4bbc34` (1,507 files); the 4,029 files against the listing of step 0: none gone, none new, the 4,022 PNG files with their md5, the two `cache_info.json` alone differing |
| the play | 80 months in 8.0 s at the fast speed, median flush 14 ms, the longest 72 ms; 40 months in 8.0 s at the normal, median 42 ms, the longest 117 ms: within the ranges of step 1 |

With a box chosen the play keeps the same pace, the region staying on the map: 80 months in 8.0 s at the fast speed, median flush 15 ms, the longest 98 ms; 40 at the normal, median 45 ms, the longest 82 ms. A month change sends nothing more for a region: the overlay is told the region, not the month.

**The pictures.** The six opening states at the three sizes are in `hoard/checkpoint_B/pages/`; `figures/step2_dashboard_box_1500x1100.png` and `figures/step2_dashboard_free_1500x1100.png` are two of them. Of the nine pictures of the Data Export page seven are identical to checkpoint A's pixel for pixel; two differ in the rectangle of the small series plot and nowhere else (the whole domain at 1500 by 1100, the box at 1900 by 1200). The pictures catch that plot in one of two states: shiny draws it for the width its container has first and again for the width it has last, and the picture is taken at a fixed moment. For the whole domain at 1500 by 1100, three more pictures at this step's code and two kept from step 1's own trials have the main area of this step's picture, pixel for pixel; checkpoint A's picture was the one in the other state.

**Checks.**

| check | result |
|---|---|
| the suite | 3,019 assertions, 0 failed, 0 skipped, in 40 s (2,936 at step 1): `test-dashboard-region.R`, new, 83; no other test file edited (`test-domain-baseline.R` 24, `test-export.R` 490) |
| the dataset's suite | 337, 0 failed, in 4 s |
| the files the plan lists as not changed | none differs from `main`. Nor do, at this step, `www/panels.js`, `www/keys.js`, `R/mod_map.R`, `R/mod_info.R`, `R/mod_series.R`, `R/cache.R`, `R/app_server.R` and `app.R`; `R/mod_data.R` and the tests of steps 0 and 1 are as they stood at checkpoint A |
| `www/portal.css` | 11 lines added at this step, none removed or changed |
| the server sets no input | no `update*Input` in `R/mod_product.R`; the scripts set no input of their own and `www/regionview.js` takes no message (`test-dashboard-region.R`) |
| headless Chrome 158 | no console line in the runs of the two new drivers, the pictures, the geometry and the plays; one in the box's driver of #3, the browser's notice when that driver resizes the page, as in #3 and at checkpoint A |

**Two things on the way.**

- The first form of the focus rule counted only the press of a pointer in the block, and gave the focus back when the click followed within 0.7 s. A button held longer would have kept the trap. The release now counts as the press does; the runs that use `www/draw.js` (the two drivers of the region on each map, the four of #3, the download against the command line) were made again at that code, and the driver holds the button a second on one choice. The runs that do not draw (the whole domain's records, the pictures, the fit at the five windows, the plays) are of the code one line earlier.
- Two pictures of the Data Export page differed from checkpoint A's and were traced, above, to the moment the picture is taken.

**Changes to the plan.**

- R3: the readout's line of the sidebar reads the Dashboard's map only and is not shown while the Data Export page is, whose map keeps its own line under it; one rule of the stylesheet (`:has()`). In a browser without that selector both lines show there.
- 4.3: the Dashboard's map is told its region only while the Dashboard shows, and on the way back (R11 read for the overlay's message too); the plan had each page send whenever the region changes.
- The count box of the image, the whole domain's, stays under the veil until step 3.
- Open, put to Holden: the lines of longitude and latitude with the whole domain. They come with a box or a free region on both maps, as on the Data Export page since #3; showing them always would change the whole domain's Dashboard, which the plan's first condition keeps as it was.

**Checkpoint B.** Put to Holden on 28 Nov 2026: the region on the Dashboard's map (`hoard/checkpoint_B/pages/`, `figures/step2_*.png`) and the checks above. The questions: his word to commit, steps 0 and 1 as they stood at checkpoint A and step 2; the lines of longitude and latitude with the whole domain or not; the readout's line in the sidebar. What does not answer yet: the key information, the series and the three panels still show the whole domain, and the count box on the map is the whole domain's under the veil; the numbers come with step 3, the series with step 4, the panels with step 5.

**Holden's reply (28 Nov 2026).** It works on his end: commit. The lines of longitude and latitude stay as they are, with a box or a free region and not with the whole domain. The readout's line is to be explained to him, and he decides at the next round. Step 3 follows. The commits of steps 0 and 1 were made from the files as they stood at checkpoint A, the suite run on them again before (2,936 assertions, 0 failed), then those of step 2.

