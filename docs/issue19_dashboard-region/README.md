# Issue #19: the Dashboard's regional view

The region tools of the Data Export page on the Dashboard: the user chooses the whole domain, a bounding box or a free region once, in the sidebar, and the Dashboard shows that region (the map marks it; the count box, the key information, the time series and the panels are the region's), while the Data Export page downloads it. A sub-issue of #3 (the data portal), after the viewer (#1) and the figure exports (#2, #15). Issue [#19](https://github.com/WFS-FEM/DataPortal/issues/19), branch `19-update-dashboard-with-regional-tools`, November 2026. The plan, with Holden's decisions (D1 to D4) and the routine calls (R1 to R14), is `issue19-dashboard-region-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the baseline of the whole domain (the suite, the stored message log, the Dashboard's geometry and pictures, the cache's listing, the flush times of a play), the ending of #3 in its folder | with A | |
| 1 | the region as a module in the sidebar; the Data Export page reads it | A (put to Holden, 27 Nov 2026): the block in its three states at three sizes; the four driver pages of #3 on the new ids, with the cells and the downloads of #3; the whole domain's Dashboard unchanged in its messages, its geometry and, pixel for pixel, its pictures; the play as fast | |
| 2 | the region on the Dashboard's map: the fitted overlay, drawing with the three tools, the scripts made safe for two maps | B | |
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
| `figures/` | the pictures of the checkpoints; `step1_sidebar_box_1500x1100.png` and `step1_data_free_1500x1100.png`: the Region block of the sidebar with a box, on the Dashboard, and with a free region, on the Data Export page |
| `hoard/` | local copies (gitignored): the evidence of each checkpoint under `hoard/checkpoint_<X>/`, and under `hoard/browser_check/` the driver pages, the runners and the logs of the checks in headless Chrome (the geometry and the play of the Dashboard, the pictures of the opening states, the four driver pages of #3 with the region's new ids) |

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

