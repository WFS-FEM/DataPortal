# Issue #19: the Dashboard's regional view

The region tools of the Data Export page on the Dashboard: the user chooses the whole domain, a bounding box or a drawn region once, in the sidebar, and the Dashboard shows that region (the map marks it; the count box, the key information, the time series and the panels are the region's), while the Data Export page downloads it. A sub-issue of #3 (the data portal), after the viewer (#1) and the figure exports (#2, #15). Issue [#19](https://github.com/WFS-FEM/DataPortal/issues/19), branch `19-update-dashboard-with-regional-tools`, November 2026. The plan, with Holden's decisions (D1 to D4) and the routine calls (R1 to R14), is `issue19-dashboard-region-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the baseline of the whole domain (the suite, the stored message log, the Dashboard's geometry and pictures, the cache's listing, the flush times of a play), the ending of #3 in its folder | with A | 6923e18 (test); the docs with step 1's |
| 1 | the region as a module in the sidebar; the Data Export page reads it | A (put to Holden on 27 Nov 2026; his word to commit on 28 Nov, with B's): the block in its three states at three sizes; the four driver pages of #3 on the new ids, with the cells and the downloads of #3; the whole domain's Dashboard unchanged in its messages, its geometry and, pixel for pixel, its pictures; the play as fast | e830029 (feat), 3fc4147 (test), 46dc73c (docs) |
| 2 | the region on the Dashboard's map: the fitted overlay with the veil, the box or the outline and the graticule, drawing with the three tools, the scripts made safe for two maps, the arrow keys after a click on a choice | B (with Holden, 28 Nov 2026): the overlay on the picture at three sizes, in both layouts, with the sidebar folded and after a resize; a region chosen and drawn on the Dashboard's map with a mouse and a finger; the same lasso on the two maps giving the same cells, and Undo across them; the hover, the series and the keys as before; the driver pages of #3 again; the whole domain's Dashboard unchanged | af5fbc6 (feat), 1c8068b (test), a2fbca2 (docs) |
| 3 | the region's numbers: the regional view (the region's download table over the viewer months), the count box on the map in the place of the picture's own, the key information of the region | C (put to Holden, 28 Nov 2026): the count box and the key information against the monthly table of the region's download, 32 months compared and equal; the picture's own box read off its pixels and covered by the region's at three sizes; the room the key information takes; the play with a region at its pace; the whole domain's Dashboard unchanged | 4608941 (feat), 18a3de4 (test), 91fdc51 (docs) |
| 4 | the region's series for each metric: one picture drawn once per region and metric into a folder of the session, shown by the message, the month line, the slider and the hover tips of the whole domain's series | D (put to Holden, 29 Nov 2026): the hover tips of every month for the four metrics against the monthly table of the region's download, for a box at two sizes and for a drawn region (27 sets of 502, all equal); the line on its month, the hover, the pick and the keys; the time of a metric change; the play with a region at its pace; the whole domain's Dashboard unchanged | 22622a3 (feat), c4f2780 (test), 893b725 (docs) |
| 5 | the three panels of the region, the class histogram, the value histogram and the samples panel, drawn when the month settles and kept for the session; the sidebar's shorter metric names; the Export dialog's line about the whole domain | E (put to Holden, 29 Nov 2026): a month step, a month seen before, a held key, the palette, the whole domain and back, a play at each speed, each with what the app drew; the plays at their pace; the whole domain's Dashboard unchanged but for the sidebar's control | a516cdd (feat) and 5b75773 (test), the sidebar's names; 707e00d (feat), 1c564bc (test), 8f7e47c (docs) |
| 6 | the checks at the final code: the Dashboard's numbers against the download's, the whole domain against its baseline of step 0, the timings | F (put to Holden with G, 29 Nov 2026): `dashboard_accuracy_issue19.R`, seven regions and every month of the record, every check passed; the whole domain's five records; the timing table | 1cc9400 (test); the docs with step 7's |
| 7 | the root README, this folder's results, the checklist, the figures; the pull request ready | G (put to Holden, 29 Nov 2026; his word on 30 Nov): his review; he merges | the docs commit after 1cc9400, then the merge of `main` into the branch |

## Files

| File | What |
|---|---|
| `issue19-dashboard-region-plan.md` | the plan as approved on 27 Nov 2026 |
| `checklist.md` | the verification of the plan's section 6, filled in as the steps complete |
| `dashboard_accuracy_issue19.R` | does the Dashboard say of a region what the region's download says: for seven regions and every month of the record, the lines the page is sent against the lines built from the download's monthly table, as text (`Rscript docs/issue19_dashboard-region/dashboard_accuracy_issue19.R` from the repository root, about three minutes; `--tamper` shows that it notices) |
| `figures/` | the pictures of the checkpoints; `step1_sidebar_box_1500x1100.png` and `step1_data_free_1500x1100.png`: the Region block of the sidebar with a box, on the Dashboard, and with a free region, on the Data Export page (step 1, when the Dashboard's map did not yet show the region); `step2_dashboard_box_1500x1100.png` and `step2_dashboard_free_1500x1100.png`: the Dashboard with a box and with a free region on its map; `step3_dashboard_box_1500x1100.png` and `step3_dashboard_free_1500x1100.png`: the same with the region's count box on the map and the region's key information; `after_C_dashboard_drawn_1500x1100.png`: the Dashboard with a drawn region after the changes that followed checkpoint C (the name, no line in the sidebar, the class histogram on an axis that scales); `step4_dashboard_box_1500x1100.png` and `step4_dashboard_drawn_1500x1100.png`: the Dashboard with a box and with a drawn region, the series the region's; `step5_dashboard_box_1500x1100.png` and `step5_dashboard_drawn_1500x1100.png`: the same with the region's class histogram, value histogram and samples panel, and "Total exposure" in the sidebar's control |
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

**Holden's reply (28 Nov 2026).** It works on his end: commit. The lines of longitude and latitude stay as they are, with a box or a free region and not with the whole domain. The readout's line is to be explained to him, and he decides at the next round. Step 3 follows. The commits of steps 0 and 1 were made from the files as they stood at checkpoint A, the suite run on them again before (2,936 assertions, 0 failed), then those of step 2. The draft pull request is #20.

### Step 3: the region's numbers: the count box on the map and the key information (28 Nov 2026)

**The code.**

- `R/region_view.R`, new, 64 lines: `region_view(product, rr)`, the view of a region: NULL for the whole domain and for a region that cannot be used, else `monthly_table()` over the viewer months, with the month as `yrmo`, made once per region. `count_box_lines()` and `count_box_message()` make the region's count box for a month. Nothing is drawn.
- `R/cache.R`: `measure_info_box()` measures the count box of the main map as the cache draws it; `measure_map_geometry()` is what the pre-render writes to `map_geometry.json`, the plot region and now the box under `info`; `map_region()` reads the file and, for a cache built before this step, measures the box at the first read and writes it back where the folder can be written.
- `R/summary.R`: `info_lines_redtide(row, product, view = NULL)`; with a view the lines are `info_lines_region()`'s. Without one the function does what it did.
- `R/mod_info.R`: the box takes the view. `R/mod_product.R`: the view, a reactive that the panels of the Dashboard read; one observer that sends the count box; the box's element beside the overlay.
- `www/regionview.js`: the `portal-count` message. `www/portal.css`: 11 lines added, none removed or changed.

**The view is the region's download table.** Everything the Dashboard says of a region at this step comes from one table, `monthly_table()` of the region over the 502 viewer months: the table a data download of the same region holds. The second condition of the plan, that the Dashboard's numbers equal the download's, is then a matter of reading the right row. The view is made when a panel of the Dashboard asks for it, so a region set on the Data Export page costs nothing more there (R11), and a view that fails shows the whole domain and says so in a notice.

**The count box on the map** (D2, R5, R13). The map's picture carries the count box of the whole domain, and the picture is never drawn again. With a region, an HTML box is laid over it: white, above the veil and the lines of the graticule, with the region's seven lines where the picture's seven lines stand, in the picture's text size and font, under a heading in bold, "In the box" or "In the free region". The heading takes the line above the picture's first line, so the box is one line taller than the picture's, upward. It takes no pointer: the map under it keeps its hover and takes the strokes. It is not shown for the whole domain, for a region that cannot be used and for a month the product lacks; then the picture's own box shows, which is the whole domain's.

Where the picture's box is, the pre-render measures (R13): the `legend()` call of `draw_map()` is repeated without plotting, on the device and in the frame of the main panel, for each of the 502 months, and the largest rectangle is kept, since the box grows with its longest line (the month of the widest box is November 1988). It goes into `map_geometry.json` beside the plot region, measured on the machine that draws the pictures, whose fonts are the pictures' fonts. No PNG and neither key changes. A cache built before this step has no such measure: the app then takes it at the first read, marks it as its own, and lays the region's box a tenth wider and a third of a line taller, for fonts that may differ.

**The key information of a region** (R4): eight lines where the whole domain has seven. For the test box in September 2018:

```
Region: 231 grid cells in the box 83.5W to 82W, 26.5N to 28N, 17,577 km2
Maximum cell: 7.7M cells/L
Area > 10k: 12,017 km2 (158 cells)
Area > 100k: 11,031 km2 (145 cells)
Area > 1M: 3,495 km2 (46 cells)
Exposure rank: 8 of 502 months, in the region
Clipping method (whole map): VIIRS + hulls nearshore
Nearshore hull fill (whole map): 32 cells (fit converged)
```

The first line is the sentence of the sidebar's line. The maximum, the three areas and the rank are the region's, the rank among the region's own 502 months; a month that is zero in the region reads "Maximum cell: none (the region is zero everywhere)" and "Exposure rank: NA", as the whole domain's box does for a zero map. The clipping method and the hull fill are properties of the whole map and say so.

**The Dashboard's numbers against the download's** (headless Chrome 158, `hoard/browser_check/count_check.html` and `count_numbers.R`). The driver opens the app on the test box, goes to seven months (the last month, November 1988, August 2005, September 2018, January 2006, January 1985, July 2021; the last month a second time at the end) and posts the count box and the key information as the page shows them. The script makes the download of the same box from the command line (`scripts/export.R redtide data all --region box:-83.5,-82,26.5,28 --items monthly`: 33,345 bytes, a monthly table of 502 rows and 37 columns), reads the table in base R, builds the lines again from its columns, with no function of the app but the one that shortens the maximum, and compares them as text: the eight lines of the box and the first six of the key information, the rank worked out from the table's 502 totals (the last two lines, the whole map's, are checked for their keys alone). At the three sizes of the window, and with the free region of the same 324 cells at one: 32 months compared, 32 equal. Some of what was compared, for the box:

| month | the count box | maximum cell | exposure rank in the region |
|---|---|---|---|
| November 1988 | exposure 108,000,000 cells/L; 90 positives, all above 1M | 1.2M cells/L | 12 of 502 |
| August 2005 | exposure 14,000,000 cells/L; 59 positives | 934k cells/L | 62 of 502 |
| September 2018 | exposure 160,000,000 cells/L; 158 positives | 7.7M cells/L | 8 of 502 |
| January 1985 | exposure 0 cells/L; 0 positives | none (the region is zero everywhere) | NA |
| October 2026 | exposure 20,900 cells/L; 21 positives | 994 cells/L | 276 of 502 |

For October 2026 the whole domain has 22,900 cells/L, 23 positives and rank 303. The test for every month of the record, for several regions, is step 6's.

**The box against the picture** (the same driver). The picture's own count box is read off the image's pixels in the browser, its text being the dark ink inside the map's frame, and the region's box must cover it:

| window | states | the picture's ink inside the region's box | clear of the box's right edge in the month of the widest box | the lines of the box against the picture's lines |
|---|---|---|---|---|
| 1100 by 800 | 5 | 5 | 5.1 px | within 0.16 px (a line is 11.3 px high) |
| 1500 by 1100 | 5 | 5 | 8.1 px | within 0.25 px (18.1 px) |
| 1900 by 1200 | 5 | 5 | 11.1 px | within 0.35 px (24.8 px) |

The states are the month the app opens on, the month of the widest box, two bloom months, and the opening month with the sidebar folded. The lines compared are the five without a letter that hangs below the line; the two with a "p" ("exposure", "positives") have the middle of their ink lower by a tenth of a line, and stand 1.2, 1.9 and 2.6 px off by that measure. The text is 31.17 px of the picture at every size, the size the picture's text has, in Arial, and starts within 0.8 px of the picture's ink. At the middle of the box the pointer finds the map's image, not the box. In R the measure is tested against the picture as drawn: the ink of the main panel lies inside the measured rectangle, in the fixture and, on the real maps, in November 1988 and the last month (`test-region-view.R`).

With "Whole domain" the region's box goes (not shown) and the key information has its seven lines again; with "Box" again the box is back with its lines; a free region with no cell yet shows no box and the seven lines.

**The room the key information takes.** Eight lines, the longer of them wrapped, need more height than seven: with the box chosen the key information is 49.9 px taller at 1100 by 800 (164.4 to 214.3), 37.8 px at 1500 by 1100 (166.2 to 204.0) and 20.8 px at 1900 by 1200 (160.5 to 181.3). The panels under it stand that much lower and the grid is 49.9, 37.8 and 5.8 px taller; the map's picture keeps its size and its place at all three. This is with a region only: the whole domain's page does not move.

**Speed.** On the real maps (`hoard/browser_check/time_view.R`, medians of seven):

| | the view, once per region | per month: the count box's message | per month: the key information's lines |
|---|---|---|---|
| the test box, 231 data cells | 30 ms | 0.3 ms | 1.1 ms |
| the free region of its 324 cells | 50 ms | 0.4 ms | 1.1 ms |
| a free region of the west half of the grid, 2,414 data cells | 100 ms | 0.3 ms | 1.1 ms |
| a box that spans the grid, 3,782 data cells | 190 ms | 0.4 ms | 1.1 ms |

The whole domain's key information takes 1.1 ms a month, as before. The measure of the picture's box over the 502 months takes 0.43 s, at the pre-render, and once at the first read of a cache built before this step.

The play, 8 s from January 2017, three times with the whole domain and three times with the box, in headless Chrome 158; every play kept its pace, 80 months in 8.0 s at the fast speed and 40 at the normal:

| play | region | median flush of the three runs | the longest |
|---|---|---|---|
| fast, a month every 100 ms | the whole domain | 14, 14, 14 ms | 60, 67, 72 ms |
| fast | the box | 14, 16, 16 ms | 79, 84, 183 ms |
| normal, a month every 200 ms | the whole domain | 50, 44, 48 ms | 86, 82, 68 ms |
| normal | the box | 54, 50, 54 ms | 82, 72, 71 ms |

With a region the median is 0 to 2 ms higher at the fast speed and 4 to 6 ms at the normal, run for run, of the size of the spread between runs at step 1 (46 to 55 ms at the normal speed with the whole domain).

**The whole domain is the Dashboard of before.**

| record | result |
|---|---|
| the messages | the stored log of step 0 reproduced, act by act (`test-domain-baseline.R`, 24 assertions, not edited): no count box is sent, and the key information's lines are made by the call of before |
| the geometry | none of the 32 lines differs from step 2's at the three sizes and with the sidebar folded |
| the pictures | at the three sizes identical to step 2's pixel for pixel, the sidebar included; identical to step 0's in the main area |
| the cache | `scripts/prerender.R redtide`: 0 months rendered and 502 up to date under both keys; the 4,029 files against the listing of step 0: none gone, none new, the 4,022 PNG files with their md5; four files differ, the two `cache_info.json` and the two `map_geometry.json`, 497 bytes where they were 164, by the one new field |
| the play | the table above |

**Checks.**

| check | result |
|---|---|
| the suite | 3,168 assertions, 0 failed, 0 skipped, in 52 s (3,019 at step 2): `test-region-view.R`, new, 147; `test-dashboard-region.R` 85 (83: the box's element in the map's cell, and the one message the script takes); `test-cache.R` 153, one line edited (the names of the geometry, with `info`); `test-domain-baseline.R` 24 and `test-export.R` 490 not edited |
| the dataset's suite | 337, 0 failed |
| the files the plan lists as not changed | none differs from `main`; `PLOT_VERSION` is "4". Not touched at this step: `www/region.js`, `www/draw.js`, `www/panels.js`, `www/keys.js`, `R/mod_map.R`, `R/mod_series.R`, `R/mod_region.R`, `R/mod_data.R`, `R/app_ui.R`, `R/app_server.R`, `app.R` |
| `www/portal.css` | 11 lines added at this step, none removed or changed |
| the drivers of step 2 | the region drawn on the Dashboard's map: the two logs of checkpoint B line for line (51 lines each); the overlay on the picture within 0.013 px (14 states) |
| the drivers of #3 | the four logs of checkpoint B apart from the fetch times; the downloads 93,739, 412,893, 86,273, 5,289 and 101,428 bytes |
| headless Chrome 158 | no console line but the one of #3's box driver, as before |

**Two things on the way.**

- The new function that gathers the map's geometry was first named `map_geometry()`, the name of the function that builds a product's map axes (`R/geometry.R`), which is sourced later and took its place: thirteen tests ended in an error on the first run of the suite. It is `measure_map_geometry()`.
- The region's box was at first as wide as its longest line with the room of the picture's left margin on both sides, 12 px wider than the picture's box in the months of long numbers. With a quarter of that room on the right the box keeps the picture's width in every month tried.

**Changes to the plan.**

- 4.4: the view holds the table and the region's label; the top of the class histogram's axis and the region's samples by month, which the three panels need, come with step 5.
- R13 as built: the measure is taken by the pre-render on every run (0.43 s) and by the app only for a cache without it; the margin for such a cache is a tenth of the width and a third of a line.
- R5: the heading stands on a line of its own above the picture's lines, so the region's box is one line taller than the picture's.
- R4: the first line is the sentence of the sidebar's line ("231 grid cells in the box ..., 17,577 km2") under the key "Region".
- The key information takes more room with a region, as measured above; the plan did not say so.
- The line of the Export Maps dialog that says its figures show the whole domain (R12) is not in this step.

**The readout's line**, which Holden asked to have explained before he decides (checkpoint B). With a box or a free region chosen, one gray line stands in the sidebar's Region block: "Point at the map to read a longitude and a latitude." With the pointer on the Dashboard's map it reads the place under the pointer to two decimals, "Longitude -83.00, latitude 27.00", the form the four fields of a box take; while a box is dragged it reads the box under the drag, "West -83.5, east -82, south 26.5, north 28 (18 by 18 cells)", before anything is written. It is there to find the numbers to type and to see what a drag will give. The Data Export page has had the same line under its own map since #3, so the sidebar's is not shown while that page is. What can be decided: keep it in the sidebar; show the place in the map's hover tip, which follows the pointer, with a box or a free region only; or drop it on the Dashboard, where the graticule already gives the degrees.

**Checkpoint C.** Put to Holden on 28 Nov 2026: the count box on the map and the key information of a region (`hoard/checkpoint_C/pages/`, `figures/step3_*.png`), and the checks above. The questions: the wording of the eight lines, "(whole map)" and "in the region" among them; the headings "In the box" and "In the free region"; the key information taller with a region; the readout's line. What does not answer yet: the time series, the two histograms and the samples panel still show the whole domain (steps 4 and 5).

**Holden's reply (28 Nov 2026).** Commit and push. "Free region" is to read "drawn region". The taller key information is acceptable. The longitude and the latitude go into the map's hover tip, as "X,XXX cells/L | XX.XX long, XX.XX lat", and the sidebar's line that says to point at the map goes with that. The class histogram, "Grid cells by class, cells/L", is to have an axis that scales with the month and not a fixed one. He asked what "so a land cell brings its coastal stations" means, and whether the two histograms and the samples panel of a region are work still to come: they are, at step 5. The step is committed as it stood at this checkpoint; the changes he asked for follow it.

### After checkpoint C: the three changes Holden asked for (28 Nov 2026)

**"Drawn region" for "free region".** Wherever a user reads it: the third choice of the sidebar and its tooltip, the hint and the line that unfolds ("How a drawn region is read"), the line that states the region ("231 grid cells in the drawn region of 324 cells, 17,577 km2"), the refusals, the heading of the count box ("In the drawn region"), the key information, the Data Export page, and the README and the summary of a download; and with them the comments of the code and the root README. What a user does not read keeps its name: the region's type `cells`, `--region cells:<file>` on the command line, `_cells_<hash>` in the names of a download's files, `WFS_PORTAL_OPEN=region:cells`. A download of a drawn region now differs from #3's in the word, in its README: the one of #3's driver is 101,433 bytes where it was 101,428, its README 14,914 bytes where it was 14,911, and still equals the command line's in 29 of 31 files. The three choices still fit their row: no line of the whole domain's geometry differs from checkpoint C's.

**The place under the pointer, in the map's hover tip.** The tip reads "X,XXX cells/L | XX.XX long, XX.XX lat": the value of the cell in its units, then the longitude and the latitude of the pointer itself, in decimal degrees to two decimals, west and south negative, as the fields of a box take them. Off the data it reads "Land / NA | ...". In the browser: "0 cells/L | -82.90 long, 27.41 lat" and "Land / NA | -81.51 long, 28.00 lat". The product's name no longer leads the tip. The tip is `www/hover.js`'s and so the same on both maps and for every region, the whole domain too. The line of the sidebar that said to point at the map is gone, with its two rules of the stylesheet; the box under a drag on the Dashboard's map, which that line showed, is said by the tip at the pointer ("West -83.5, east -82, south 26.5, north 28 (18 by 18 cells)") and leaves with the stroke. The Data Export page keeps the line under its own map, from #3, which now says what the tip says.

**The class histogram scales.** "Grid cells by class" took the top of its axis from the largest class of the whole record, so that the bars could be compared during a play; in a month of a few cells no bar showed. Its axis now ends at the month's own largest class, and counts in whole cells (the ticks `barplot()` would draw, the whole numbers among them). `draw_bands()` already had this path; the cache's panel now takes it. It is a change of the pictures, so `PLOT_VERSION` is 5 and the cache has new keys: `b2ab7733` for `42c21f97` and `589f2c2b` for `3d4bbc34`. The pre-render drew the 502 months again in 72.7 and 46.6 s. Old and new compared file by file: of the 4,022 PNG files, 501 class histograms have other bytes; the 502nd, the month that holds the record's largest class, and every map, thumbnail, value histogram, samples panel and series have the bytes of before. The one-page dashboard of the Export Maps dialog keeps the record's axis; that is put to Holden.

**What this does to the plan's first condition.** The whole domain's Dashboard now differs from the one of before this issue in these two things, by Holden's word: the axis of the class histogram and the text of the map's tip. The stored log of the whole domain's messages was written again for the new keys: its 90 lines are the lines of before once the two keys in the pictures' addresses are masked (42 addresses under one key, 18 under the other, then and now). The geometry of the whole domain's page is checkpoint C's at the three sizes and with the sidebar folded; its pictures differ in the class histogram's rectangle, in the third choice's name in the sidebar and, in the largest picture, where the footer shows, in the key it prints.

**The plan's list of files not changed** no longer holds for seven of them, each by one of the three changes: `R/region.R`, `R/data_tables.R`, `R/export_data.R` and `scripts/export.R` (the word), `R/plot_bands.R` and `R/style.R` (the histogram and the version), `www/hover.js` (the tip). The others do not differ from `main`.

**Step 5 after this** (R7): the region's class histogram scales with the month too, in place of an axis fixed over the region's record.

**"So a land cell brings its coastal stations."** Holden asked what the sentence of the sidebar means. A drawn region is a set of grid cells, and a sample belongs to it when the grid cell it falls in is one of them. The grid counts some cells along the shore, in bays and inlets, as land: they hold no map value, but FWC samples were taken in them. Shading such a cell adds no cell value to the region and does add those samples to its samples table. A box works otherwise: it takes a sample by the sample's own longitude and latitude.

**Checks.**

| check | result |
|---|---|
| the suite | 3,186 assertions, 0 failed, 0 skipped, in 46 s (3,168 at step 3): `test-dashboard-region.R` 95 (the tip and the map without a line), `test-plot.R` 69 (the histogram that scales), the words in six test files; `test-domain-baseline.R` 24, against the log written again; `test-export.R` 490 and `test-export-data.R` 364 not edited |
| the numbers | the count box and the key information against the download's monthly table, for the box and for the drawn region of its cells: 16 months compared, 16 equal |
| the region drawn on the Dashboard's map | 51 lines at each of two sizes, no error: the tip with the cell's value and the place; the box under a drag in the tip; no line in the sidebar; "Drawn region" in the status and the refusal |
| the overlay on the picture | within 0.009 px (6 states) |
| the drivers of #3 | the four logs of checkpoint C apart from the fetch times, the new key in the pictures' addresses and the word; the downloads 93,739, 412,893, 86,273 and 5,289 bytes as before, the drawn region's 101,433 |
| the play, the whole domain | 80 months in 8.0 s, median flush 11 ms; 40 in 8.0 s, median 48 ms |
| headless Chrome 158 | no console line but the one of #3's box driver |

**Put to Holden.** His word to commit; whether the Data Export page's line under its map should go too, now that the tip gives the place; whether the exported one-page dashboard should take the scaling axis; whether the sentence about land cells should be worded again. The old cache folders, `42c21f97` and `3d4bbc34`, are still on disk and are removed by `scripts/prerender.R redtide --prune`; a deployed copy needs the pre-render run once for the new keys.

**Holden's reply (29 Nov 2026).** Commit and push. The Data Export page's line under its map goes too. The tip is to read "N cells/L | XX.XX °N, YY.YY °W". The class histogram of the exported one-page dashboard scales as well, "to be consistent". The sentence about land cells is to be worded as the explanation words it. The three changes are committed as they stood (`95df4a7` feat, `ce04bf8` test, `03cec68` docs); these four follow them.

### The four changes of 29 Nov 2026

**The tip reads "N cells/L | XX.XX °N, YY.YY °W".** The latitude first, then the longitude, each to two decimals, without its sign and with the letter of its side (N or S, E or W): "0 cells/L | 27.41 °N, 82.92 °W", "Land / NA | 28.00 °N, 81.51 °W" (`www/hover.js`, `degrees()`). The four fields of a box still take signed decimal degrees, west negative, as the line that unfolds under them says; the box under a drag is said in that form ("West -83.5, east -82, south 26.5, north 28 (18 by 18 cells)").

**No line reads the pointer, on either map.** The Data Export page's line under its map ("Point at the map to read a longitude and a latitude.", from #3) is gone as the sidebar's went: `www/region.js` makes no line and listens to no pointer (46 lines shorter), `www/draw.js` says the box under a drag in the tip on both maps, the stylesheet loses the line's two rules, and the Dashboard's map no longer has to say that it has none (`data-readout`). The series plot of the Data Export page stands higher by that line. A finger has no hover and so no tip: on a tablet the place is read from the graticule, and the box under a drag is still said at the finger.

**The exported one-page dashboard scales as the app's panel does.** `draw_dashboard()` takes no fixed top for the class histogram any more (its `ymax` is NULL by default; a number still fixes it); `bands_ymax()`, the record's largest class (836 cells), is gone with its last caller. The page of October 2026 from the Export Maps code, 23 cells in one class, has an axis of 0 to 25 (`hoard/checkpoint_C3/export/`). The cache does not change: the panel of the app was already on the month's scale, and `PLOT_VERSION` stays 5.

**The sentence about land cells.** In the sidebar, under "How a drawn region is read": "A cell is in the region when it is outlined or shaded; a sample when its cell is, so shading a land cell on the coast includes the samples taken there." The same idea in the root README, and in the README of a download, where the file of the region's cells is described: "A land cell has no map value; a land cell on the coast includes the samples taken there." The download of a drawn region differs by that sentence: the one of #3's driver is 101,429 bytes where it was 101,433.

**Checks.**

| check | result |
|---|---|
| the suite | 3,190 assertions, 0 failed, 0 skipped, in 46 s: `test-dashboard-region.R` 96, `test-plot.R` 72 (the exported page on the month's scale: the same when another month of the record grows, another picture with a fixed top); `test-domain-baseline.R` 24 and `test-export.R` 490 not edited |
| the tip, in headless Chrome 158 | on the Dashboard's map and on the Data Export page's: the value and the place in the new form; no tip off the map, on the color scale or on the title; no line that reads the pointer anywhere on the page |
| the region drawn on the Dashboard's map | 51 lines at each of two sizes, no error; the box under a drag in the tip on both maps |
| the drivers of #3 | 23, 40, 31 and 36 lines, no error; the downloads 93,739, 412,893 and 86,273 bytes as before, the drawn box's 5,288; the drawn region's against the command line's, 29 of 31 files the same by size and checksum, as before |
| the whole domain's Dashboard | none of the 32 lines of its geometry differs from the last check at the three sizes and with the sidebar folded; its three pictures and the pictures of the Dashboard with a box and with a drawn region identical to the last check's, pixel for pixel; the play at its pace (80 months in 8.0 s, 40 in 8.0 s) |
| the cached series | each of the four drawn again has the bytes of the cache |

**Put to Holden** with step 4: his word to commit these four. Committed on his word of 29 Nov 2026: `00f6e44` (feat), `6a724b6` (test), `67be15d` (docs).

### Step 4: the region's series (29 Nov 2026)

With a box or a drawn region chosen, the time series of the Dashboard is the region's: the metric chosen in the sidebar, summed or counted over the region's grid cells, month by month over the 502 months. It is still the slider it was: the red line stands on the month shown, a press or a drag on the plot picks a month, the hover names the month and its value. The two histograms and the samples panel still show the whole domain (step 5).

**The code.**

| file | change |
|---|---|
| `R/region_view.R` | `region_series_title()`; `draw_view_series()`, the series of a region on the open device; `region_series()`, the series as the app shows it, drawn once per region and metric; `region_store()`, the session's folder of pictures, with `region_store_root()`, `region_store_register()` and `REGION_STORE_PREFIX` |
| `R/mod_series.R` | `mod_series_server(..., view, store)`; `series_message(..., region)`; `series_tips(product, metric, x)` |
| `R/mod_product.R` | the session's store; `dash_view`, the view while the Dashboard shows; the two handed to the series' module |
| `R/plot_series.R` | a series that is zero in every month stands on an axis from 0 to 1 |
| `app.R` | `region_store_register()`, once |
| `tests/testthat/test-region-series.R` (new) | 115 assertions |
| `tests/testthat/test-region-view.R` | one assertion made two: the file of the regional view draws one picture, the series |

No script and no rule of the stylesheet changes: `www/panels.js`, `www/series.js` and `www/hover.js` do for the region's series what they do for the whole domain's.

**One picture per region and metric.** The series is the one thing of the Dashboard that has to be drawn for a region so far, and it does not move with the months: `draw_view_series()` calls `draw_series()`, the function that draws the cache's series, with the region's column of the view's table (step 3: the monthly table of the region's download) in the place of the summary's, so the eras are shaded and the months are ticked as in the whole domain's picture, at the cache's size (1,800 by 440 px). The y axis is the region's own. The title names the metric and the region (R6): the metric's label in the style up to its first comma, then the region's label, "Total exposure in the box 83.5W to 82W, 26.5N to 28N", "Grid cells at or above 10k cells/L in the drawn region of 324 cells"; the style file does not change. `draw_series()` returns the geometry of the picture, and the message of the whole domain's series, `portal-series`, carries the region's picture, that geometry and the region's hover tips; a month change then moves the line as it does for the whole domain, with no drawing.

**The session's store** (R9, built at this step since the series needs it; the three panels of step 5 will use it). `region_store()` gives a session a folder of its own under `tempdir()`, named at random, and in it a folder per region, `r1`, `r2`, and so on, so that the address of a picture, `regional/<session>/r1/series_exposure.png`, names the region it was drawn for and no picture is ever replaced under an address the browser holds. A region's folder is deleted one change of region late, the session's folder when the session ends. `app.R` registers the one resource path, `regional`. Nothing is written under `cache/`, and a session that keeps the whole domain makes no folder.

**Only while the Dashboard shows** (R11). The series' module asks for the view through `dash_view`, which is NULL for the whole domain, for a region that cannot be used and while another page shows: a stroke on the Data Export page draws no series, the series behind it stays the whole domain's, and the region's is drawn on the way back. A session that keeps the whole domain never reads the page shown there, and sends the messages of before (`test-domain-baseline.R`, not edited).

**A series of zeros.** A region no bloom ever reached has a metric that is zero in all 502 months (a box of four cells offshore: all four metrics), and `plot()` would draw such a line on an axis from -1 to 1. `draw_series()` now gives it an axis from 0 to 1; a series with any value takes the axis it took. The four cached series of the whole domain, drawn again with the code as it is, have the bytes of the cache.

**The numbers against the region's download** (`series_check.html`, `series_numbers.R`; headless Chrome 158). The app opens on the test box; the driver chooses each of the four metrics, twice, and posts the hover tips of all 502 months as the page holds them. `series_numbers.R` makes the same region's download with `scripts/export.R`, reads its monthly CSV in base R and builds the tips again from its columns (`exposure` to three figures in cells/L; `n_ge10k`, `km2_ge10k` and `n_gt1M` to the integer). For the box at 1500 by 1100 and at 1100 by 800, and for the drawn region of the same cells (324 listed, given to the command line as a file of cells): 27 sets of 502 tips, 27 equal. In the box the exposure is above zero in 324 months, the cells above 1M in 66.

**The line, the hover, the pick, the keys** (the same driver, the three runs alike). The line stands on its month's place by the geometry within 0.01 px, in October 2026 as the app opens, after a pick and after an arrow key. The hover on the pixel of September 2018 reads "2018-09 | 160,000,000 cells/L", the tip the page holds for that month, where the whole domain's reads "2018-09 | 310,000,000 cells/L". A press on the plot there takes October 2026 to September 2018, the series staying the region's; the left arrow steps to August 2018; End returns to October 2026. "Whole domain" brings the cache's series and its tips back; the region chosen again shows the picture of before under its address of before, not drawn again. On the Data Export page the Dashboard's series, not shown, is the cache's; back on the Dashboard it is the region's, under the address of before. (A mouse event lands on a whole pixel and a month of the series is 0.7 to 1.2 px wide in these windows, so the driver hovers and presses a pixel and names the month that pixel belongs to.)

**The time of a metric change.** In the browser, from the choice in the sidebar to the new picture loaded: a metric not yet drawn for the region, 117 to 235 ms (nine changes); a metric seen before, 53 to 69 ms (fifteen). In the app's own output a drawing takes 51 to 129 ms (twelve draws, the one at the app's opening among them). In R alone (`time_series.R`): the view of the test box 91 ms, of a box that spans the grid 255 ms; a series 36 to 49 ms once the first of the process is drawn (236 ms, the graphics device's start); asked again 0.02 to 0.03 ms. The pictures are 44 to 106 KB.

**The play.** Three plays at each speed with the whole domain and three with the box, 8 s from January 2017: every play kept its pace (80 months at the fast speed, 40 at the normal). The medians of the flush: the whole domain 10, 11 and 12 ms and 40, 40 and 41 ms; with the box 12, 12 and 12 ms and 44, 45 and 44 ms. With the box the series is drawn once, before the play.

**The whole domain's records.** The stored log of its messages reproduced (`test-domain-baseline.R`, 24 assertions, not edited). None of the 32 lines of its geometry differs from the last check at the three sizes and with the sidebar folded; its three pictures identical to the last check's pixel for pixel, as are the three of the Data Export page at 1500 by 1100 (the whole domain, a box, a drawn region). `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date under both keys.

**Checks.**

| check | result |
|---|---|
| the suite | 3,306 assertions, 0 failed, 0 skipped, in 48 s: `test-region-series.R` 115 (new), `test-region-view.R` 148; `test-domain-baseline.R` 24, `test-modules.R` and `test-export.R` (490) not edited |
| the series against the download | 27 sets of 502 tips, 27 equal |
| the count box and the key information against the download (step 3) | 8 months compared, 8 equal |
| the region drawn on the Dashboard's map (step 2) | 51 lines, no error |
| headless Chrome 158 | no console line in the runs of this step |

**Changes to the plan.** The session's store is built at this step and not at step 5, and a session's folder is named at random, not by the session's token. `R/plot_series.R`, on the plan's list of files not changed, gains the axis of a series of zeros. While another page shows, the Dashboard's series is the whole domain's, since nothing regional is done there (R11).

**Checkpoint D.** Put to Holden on 29 Nov 2026, with the four changes above: the region's series (`figures/step4_*.png`). The questions: the title's wording; the sidebar's control, whose first choice still reads "Total exposure, summed over the Gulf domain" while the picture's title names the region; the y axis, which is the region's own. What does not answer yet: the two histograms and the samples panel still show the whole domain (step 5).

**Holden's reply (29 Nov 2026).** Commit and push, and continue. The title's wording "looks good". The sidebar's control is to read "Total exposure", the label shortened for every region, the whole domain too. The region's own y axis stays. The four changes and this step are committed as they stood; the shorter label follows with step 5.

### The sidebar's metric names (29 Nov 2026)

Holden's word at checkpoint D. The "Time series" control names each metric by its short name, the style's label up to its first comma (`series_metric_name()`, `R/mod_series.R`): "Total exposure" where it read "Total exposure, summed over the Gulf domain"; the three other names have no comma and do not change. The name holds for the whole domain and for a region alike; the picture's title says which is shown: the whole domain's series keeps its whole title, a region's is "Total exposure in the box ...". The style file does not change, so neither do the cache's keys. The control is one line shorter: the sidebar's content is 45 px shorter at each of the three sizes (3 of the 32 lines of the whole domain's geometry, the sidebar's own), and the whole domain's three pictures are the pictures of checkpoint D pixel for pixel right of the sidebar. Committed on Holden's word at checkpoint E: `a516cdd` (feat), `5b75773` (test); its docs with step 5's.

### Step 5: the region's class histogram, value histogram and samples panel (29 Nov 2026)

With a box or a drawn region chosen, the three panels that depend on the month are the region's: "Grid cells by class" counts the region's cells, on the month's own scale; "Grid cells by value" bins the region's cells; the samples panel shows the samples the region holds, with its counts in the legend and its outline on the map. They are drawn when the month settles (D3, Holden's choice): while the months run nothing is drawn and the three panels keep the picture they have, dimmed; about a quarter of a second after the month stops, the pictures of that month are drawn and shown. A month seen before in the session shows at once.

**The code.**

| file | change |
|---|---|
| `R/region_view.R` | the view gains `name` ("Box", "Drawn region") and `samples`, the region's samples by month; `region_panel_title()`, `title_cex()`, `draw_region_outline()`, `draw_region_panel()`; `region_frame_name()`, `region_frame_drawn()`, `region_frame()`; `region_frames()`, what an image is told and what the drawer draws; `REGION_PANEL_KINDS` |
| `R/mod_map.R` | `mod_image_server(..., frames)` |
| `R/mod_product.R` | the frames of the session, the watch of the settling and the drawer; `playing`; the Export dialog told the region |
| `R/app_server.R` | `input$playing` handed to the products |
| `R/mod_series.R` | `series_metric_name()`, used by the sidebar's control |
| `R/mod_export.R` | `export_region_note()`; `export_dialog(..., note)`; `mod_export_server(..., region)` |
| `www/panels.js` | the `portal-img` message learns `wait` |
| `www/keys.js` | the play's state reported as `input$playing` |
| `www/portal.css` | two rules added: the dimming of a waiting panel, the Export dialog's line |
| `config/redtide.R` | `settle_ms = 250` |
| `tests/testthat/test-region-panels.R` (new) | 265 assertions |
| `tests/testthat/test-region-series.R`, `test-region-view.R` | the control's names (124, from 115); the view's two new parts and the two kinds of picture the regional file draws (148) |

**The pictures.** `draw_region_panel()` calls the plot functions of the cache's panels, with the cache's sizes and margins: `draw_bands()` on the region's row of the view's table (the monthly table of the region's download), `draw_dist()` on the month's values with every cell outside the region set to NA, `draw_samples()` on the rows of the samples the region holds, the rows the table's sample columns count, and then `draw_region_outline()`: the box as typed, or the edge of the cells a drawn region lists, dashed, each run of edges along one line as one stroke. The titles name the region by the sidebar's name (R7): "Box: grid cells by class, cells/L", "Drawn region: grid cells by value", "Box: FWC samples, October 2026"; a title wider than its picture is made smaller to fit (`title_cex()`: "Drawn region: grid cells by class, cells/L" is the one that needs it). In R alone a frame takes 10 to 11 ms (the class histogram), 9 to 10 ms (the value histogram) and 34 to 39 ms (the samples panel) once the process has drawn one.

**The frames** (R9). A frame is a file in the region's folder of the session's store (step 4): `hist_<month>.png`, `samples_<month>.png`, and `dist_<key>_<month>.png` with the key of the palette shown, since the value histogram is drawn in the map's colors. A frame is drawn once per session, region and month.

**The pace.** At the panels' pace (the 100 ms throttle of before) each of the three image modules asks `region_frames()` what to tell its image: the frame's picture when the session has drawn it; else a mark that the image waits, sent once (`wait: true`: `www/panels.js` adds the class `panel-wait`, the stylesheet dims the picture to 35%, and the picture stays); and for the whole domain, a region that cannot be used, another page showing or a month the product lacks, the cache's picture, the message of before. The drawer, an observer of lower priority than every panel, draws what the month lacks once neither the month nor the region has changed for `site$settle_ms` (250 ms) and the play is off (R8), and sends each frame with `wait: false`; the dimming goes when the new picture has loaded. The play's state comes from the browser: `www/keys.js` reports `input$playing` when the slider's own animation starts or stops. The palette, the play stopping and the Dashboard showing again bring the drawer too, at once when the month and the region stand still.

**The settling, and a fault found on the way.** The first build watched the settling with `shiny::debounce()`. In a play with a region the server slowed down as the play went on: at 100 ms a month its flushes grew from about 20 ms to more than 150 ms within 6 s, and the page fell twelve months behind its own slider. The cause: while its input keeps changing, `debounce()` leaves one more timer running for every change, and a play never pauses. The settling is now watched by one timer at a time, which looks twice in `settle_ms`; two looks in a row that find no change settle it. So the frames are drawn 250 ms after a single step, and at most half as much again after the last of many. The whole domain is not watched at all: what is watched is NULL then and reads no month. With this the same play has flushes of 14 ms at the median and keeps its pace. `shiny::testServer`, whose clock is a mock, shows none of it: only the run in the browser did.

**In the browser** (headless Chrome 158, `panels_check.html`: a watcher samples the three images every 20 ms; the app prints every draw; `panels_draws.R` sets the draws against the months the Dashboard rested on). The test box at 1500 by 1100 and at 1100 by 800, the drawn region of its cells at 1500 by 1100:

| what | result |
|---|---|
| a month step, the session warm | the three frames shown 448 to 486 ms after the key (six steps); the panels marked meanwhile; the first step of a session takes 702 to 997 ms, its month change being the slow first of every session |
| back to a month seen before | its three frames shown 90 to 121 ms after the key, and no panel ever marked |
| a key held for twelve steps (1.2 s) | no frame drawn for the months passed; the frames of the last shown 444 to 538 ms after the last step |
| the palette switched | the value histogram alone takes a new picture, 106 to 148 ms after the click; switched back, the frame of before in 23 ms |
| "Whole domain" and the region again | the cache's pictures, no mark; then the region's frames of before under their addresses of before, 191 to 287 ms after the click |
| the Data Export page and back | the cache's pictures behind that page; the region's frames of before 92 to 151 ms after the click |
| what the app drew | 16 frames in each run, each of a month the Dashboard rested on (the month it opened on, the stepped ones, the last of the held key) and the value histogram once more for the other palette: none of a month passed through |

**The plays** (the same driver, the box, 6 s from January 2017 at each speed):

| speed | during the play | after the stop |
|---|---|---|
| a month every 500 ms | 12 months; no panel takes a new picture; marked in 271 to 273 of 301 samples | the three frames of the month it stops on 403 ms after the click |
| every 200 ms | 30 months; no new picture; marked in 285 to 287 of 299 samples | 406 ms after the click |
| every 100 ms | 60 months; no new picture; marked in 292 to 294 of 301 samples; the flush of a month change 14 ms at the median, 90% under 25 ms | 465 ms after the click |

In each run the app drew nine frames: three for the month it opened on, three for January 2017, three for the month the play stopped on. Over the six runs a class histogram took 11 to 64 ms to draw, a value histogram 11 to 83 ms, a samples panel 37 to 138 ms.

**The plays at their pace** (`play_repeat.sh`, three plays of each at each speed, 8 s): every play ran its 80 or 40 months, with the whole domain and with the box. The medians of the flush: the whole domain 14, 13 and 14 ms at the fast speed and 54, 79 and 63 ms at the normal; with the box 16, 14 and 16 ms and 62, 59 and 62 ms. The machine was slower in the evening of these runs than in the morning's (the whole domain's normal play had 40 ms at step 4); in R alone, the product's module stepped through the same 80 months on `shiny::testServer` takes the same time per month with the code of step 4 and with this step's first build, for the whole domain and for the box (35 to 53 ms a month at the median in twelve runs of each, no difference beyond the spread).

**The Export dialog** (R12). With a region chosen the dialog opens with one line: "These figures show the whole domain, not the box 83.5W to 82W, 26.5N to 28N. The region's numbers are a download of the Data Export page." With the whole domain it is the dialog of before, with no line (`test-export.R` not edited, 490).

**The whole domain's records.** The stored log of its messages reproduced (`test-domain-baseline.R`, 24 assertions, not edited): a session that keeps the whole domain is told nothing of waiting, and nothing watches its months. Its geometry and pictures: as under the sidebar's metric names above. `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date under both keys. `www/portal.css` gains 4 lines; none is removed or changed.

**Checks.**

| check | result |
|---|---|
| the suite | 3,580 assertions, 0 failed, 0 skipped: `test-region-panels.R` 265 (new), `test-region-series.R` 124, `test-region-view.R` 148; `test-domain-baseline.R` 24, `test-modules.R` and `test-export.R` (490) not edited |
| the series against the download (step 4) | 9 sets of 502 tips, 9 equal |
| the count box and the key information against the download (step 3) | 8 months compared, 8 equal |
| the region drawn on the Dashboard's map (step 2) | 51 lines, no error, in 12 runs of 13 |
| headless Chrome 158 | no console line in the runs of this step |

**The thirteenth run.** One run of the step 2 driver stopped at its drag of a box: the fields held the drawn box and the app never answered. It was the browser, not the app: that run's page had opened in a headless Chrome left alive by a run 110 minutes earlier with the same profile folder (one log holds lines of both times under one process id), and that browser's network service crashed during the run. The driver's runner now gives every run a profile folder of its own; the twelve other runs, on the same code, are complete.

**A picture taken too early.** The runner of the pictures lets Chrome run the page's clock ahead (`--virtual-time-budget`); the server's quarter of a second is real time, so a picture of the app opened on a region showed the three panels still waiting. `shot_wait.html` holds the page's clock until the panels are drawn; the figures of this step are taken through it.

**Changes to the plan.** The class histogram of a region scales with the month, as the whole domain's does since checkpoint C (R7 had its axis fixed over the region's record). The titles name the region by the sidebar's name, "Box:" or "Drawn region:", which fits the small panels, where the count box's "In the drawn region" did not. The settling covers the region as well as the month, so a burst of strokes draws the last region once. `R/mod_thumbs.R`, `R/mod_notes.R`, `R/mod_month.R`, `www/series.js`, `www/preload.js` and `www/range.js` do not differ from `main`.

**Checkpoint E.** Put to Holden on 29 Nov 2026 (`figures/step5_*.png`): the three panels of a region and their pace; the shorter names of the sidebar's control; the Export dialog's line. The questions: the titles ("Box: grid cells by class, cells/L"); the dimming while a panel waits (35%); the quarter of a second. What does not answer to the region: the thumbnails and the red tide reports, which stay the whole domain's by the plan (R10), and the exported figures (D4).

**Holden's reply (29 Nov 2026).** Commit and push. "The panel titles, the dimming, and the wait all seem appropriate. Please continue." The shorter names and this step are committed as they stood.

### Step 6: the checks at the final code (29 Nov 2026)

No code of the app changes at this step; the code checked is the code of step 5 (`707e00d`). One case joins the tests, a region that cannot be used while the three panels show a region's frames (`test-region-panels.R`, 275 assertions): the suite is 3,590 assertions, 0 failed, 0 skipped, and the dataset's 337.

**The Dashboard's numbers against the download's** (`dashboard_accuracy_issue19.R`; the plan's second condition). For each region the script makes the download from the command line, as a user would, and reads its files in base R. It then runs the Dashboard itself for that region: the product's module on `shiny::testServer` with the real product, the region set through the inputs the browser sets, stepped through all 502 months, keeping what the page is sent, as text. The same lines are built from the download's monthly table with no function of the portal, and the two are compared as text. The three panels that are pictures are compared by what they are drawn from.

The regions: the test box (231 grid cells); a drawn region of the cells of that box (324 listed, 231 with data); a drawn region with a ragged edge, a disk on the coast and a patch offshore (169 listed, 143 with data); and four boxes that divide the grid (1,312, 861, 1,224 and 385 cells).

| check | compared | differing |
|---|---|---|
| 1. the count box on the map | 28,112 lines (8 lines, 502 months, 7 regions) | 0 |
| 2. the key information | 28,112 lines; the two lines of the whole map against the whole domain's Dashboard | 0 |
| 3. the hover tips of the series, four metrics | 14,056 tips | 0 |
| 4. the counts the class histogram and the samples panel's legend are drawn from | 42,168 numbers (12 columns, 502 months, 7 regions) | 0 |
| 5. the samples the samples panel draws, against the download's samples, row for row (the first three regions) | 115,918, 115,909 and 82,558 rows | 0 |
| 6. the cell values the value histogram bins, against the download's cell values (the first three regions) | 115,962, 115,962 and 71,786 values | 0 |
| 7. the four boxes summed, against the whole domain's own count box | 3,782 cells, each once; 3,514 numbers; 3,514 lines as the pre-render prints them into the cached maps | 0 |

"Every check passed", in 193 s. With `--tamper` (one month's exposure of the test box's table raised by 1% and its maximum doubled, another month's count of a class raised by one, after the table is read) checks 1 to 4 fail for the test box: 2 lines of the count box, 1 line of the key information ("Maximum cell: 52.3M cells/L" on the page, "104.7M" in the altered table), 1 tip, 1 count.

**The whole domain against its baseline of step 0.** The plan's first condition, as amended by Holden's words on the way:

| record | at the final code |
|---|---|
| the messages of a session that chooses no region | the stored log reproduced, act by act (`test-domain-baseline.R`, 24 assertions); the log was written again once, after checkpoint C, for the cache's new keys, and equals the log of step 0 once the keys are masked |
| the geometry of the page, the grid and every panel | 4 of the 32 lines differ from step 0's at each of the three sizes: the sidebar's three (its content 895.6 px where it was 855.3: the Region block, less the line the shorter metric name saves) and the line that lists what the map's cell holds (the image, and now the overlay's box); 1 line, that one, with the sidebar folded |
| the pictures | right of the sidebar every pixel is step 0's but in the class histogram's rectangle, whose axis scales with the month by Holden's word (and, in the largest picture, the footer, which prints the cache's key) |
| the cache | 0 months rendered and 502 up to date under `b2ab7733` and `589f2c2b`; against step 0's files, 501 of the 502 class histograms have other bytes (Holden's change, `PLOT_VERSION` 5) and the other 3,521 PNG files the bytes of step 0 (after checkpoint C); the map's geometry file carries one more field |
| the speed | every play runs its 80 months (fast) and 40 months (normal) in 8 s, as at step 0; the flush of a month change at the fast speed 13 to 14 ms at the median (12 ms at step 0, 10 to 17 ms across the steps); the normal speed's median moved with the machine from run to run (40 to 79 ms, 46 ms at step 0), with the whole domain and with a box alike |

The whole domain's Dashboard differs from the one of before the issue in what Holden asked for: the Region block in the sidebar, "Total exposure" in the series control, the map's hover tip with the place under the pointer, and the class histogram's axis.

**The plan's list of files not changed, against `main`.** Do not differ: `R/data_grids.R`, `R/export.R`, `R/plot_map.R`, `R/plot_dist.R`, `R/plot_samples.R`, `R/plot_export.R`, `config/style/redtide.json`, `R/mod_thumbs.R`, `R/mod_notes.R`, `R/mod_month.R`, `www/series.js`, `www/preload.js`, `www/range.js`, `tests/testthat/test-export.R`, `tests/testthat/test-export-data.R`, the fixture bundle and its maker. Differ, each by a change recorded above: `R/region.R`, `R/data_tables.R`, `R/export_data.R`, `scripts/export.R` (the words "drawn region"; the land-cell sentence), `R/plot_bands.R`, `R/plot_dashboard.R`, `R/style.R` (the histogram that scales, `PLOT_VERSION` 5), `R/plot_series.R` (the axis of a series of zeros), `www/hover.js` (the tip). `www/portal.css` against `main`: 64 lines added, 5 removed or reworded: the two rules of the line that read the pointer under the Data Export page's map, the two lines of the comment above them, and one comment line that said "free region"; no rule of the Dashboard's grid or panels among them.

**The timings** (the final code; R alone on the real product, `timings_final.R`, medians; the browser's from checkpoint E, headless Chrome 158):

| what | when | time |
|---|---|---|
| the view of a region (its download's table over 502 months, its samples by month) | once per region | 43 to 49 ms for the test box and the drawn region of its cells, 171 ms for a box that spans the grid |
| a series | once per region and metric | 40 to 48 ms in R; in the app 51 to 129 ms; a metric change in the browser 117 to 235 ms the first time, 53 to 69 ms after |
| the count box's message | every month | 0.30 to 0.38 ms |
| the key information's lines | every month | 0.84 to 1.08 ms (the whole domain's: 1.05 ms) |
| the three frames of a month | when the month settles, once per session | in R 10 to 12 ms (the class histogram), 10 to 12 ms (the value histogram), 34 to 47 ms (the samples panel), 55 to 71 ms together; in the app 11 to 64 ms, 11 to 83 ms and 37 to 138 ms |
| a month step with a region, the key to the three frames shown | | 448 to 486 ms with the session warm; a month seen before 90 to 121 ms |
| a play with a region | | at its pace at the three speeds; nothing drawn; the frames 403 to 465 ms after the stop |

**What stays Holden's to check by hand** (checklist item 21): a region drawn with a real mouse and with a finger on a tablet; the arrow keys after a real click on a choice; the look of the pictures, the dimming among them; the page on a narrow screen, where the region's tools are in a sidebar that folds away.

### Step 7: the root README, and the pull request (29 Nov 2026)

`README.md`: the Dashboard's regional view in "The app" (the choice in the sidebar, what the map and each panel show, what is drawn and when, what stays the whole domain's); the Data Export page reading the app's region, and the hover tip in the place of the line under its map; `settle_ms` and the two `region:` forms of `WFS_PORTAL_OPEN` among the settings; `R/mod_region.R`, `R/region_view.R` and `www/regionview.js` in the layout; the tests, 3,590 assertions, and this folder's checklist.

**Parked, each for its own issue** (the plan's section 7): the map zoomed to the region; a region's figures in the Export Maps dialog; one region across several products on the same grid; drawing a region's frames ahead of a play; the region on the thumbnails; hiding the Dashboard's controls on the Data Export page; a finger cannot scroll the page on a map while a box or a drawn region is chosen.

**Checkpoints F and G.** Put to Holden together on 29 Nov 2026: the script's output, the whole domain's records and the timings (F); the root README and the pull request, #20, a draft until his word (G); who merges and deletes the branch, with a merge commit.

**Holden's reply (30 Nov 2026).** "Please commit and push, then mark the PR ready. I'll review and edit the ReadMe and merge." Steps 6 and 7 are committed as they stood; the pull request is marked ready; the merge is his.

**`main` merged into the branch (30 Nov 2026).** Holden edited the root README on `main` that morning (`d7a1e6c`: the opening paragraph, and the section "The app", now "About the DataPortal"), in the paragraphs step 7 changes. `main` is merged into the branch after the docs commit of this step so that the pull request has no conflict: his wording is kept, and the regional view is added to it. The other commits `main` gained are the automated snapshots of the reports dataset.

**The merge (30 Nov 2026), recorded at step 0 of #10.** Holden merged pull request #20 with a merge commit (`d6deb1d`, 14:18 UTC) and deleted the branch; the cache holds the two current key folders only (`b2ab7733`, `589f2c2b`). On `main` at that commit, the same day: the suite 3,590 assertions, 0 failed, 0 skipped (107 s), and the dataset's suite 337; `scripts/prerender.R redtide` renders 0 months and finds 502 up to date under each key; the app starts under both presets (`docs/issue10_hosting/`, step 0).

