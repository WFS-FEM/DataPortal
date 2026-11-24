# Issue #15: the GIF animation over a range of months

The maps of a range of months as one GIF, from the Export dialog and from `scripts/export.R`, in either map palette, with its provenance. Each frame is the map of a month with the total exposure series as an inset, the month of the frame marked by a red line (Holden, 23 Nov 2026). The provenance is on a closing frame that the user adds by a box in the dialog; without it, the default, the animation starts again at once. Part (c) of issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), split out on 23 Nov 2026. Issue [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15), branch `15-exports-gif-animation`, November 2026. The plan, with the decisions kept from #2 (E4 to E6) and the questions Holden decides from the measurements (G1 to G8), is `issue15-gif-animation-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs. One difference from #2: this folder holds a script, `measure_gif.R`, because the encoder is chosen from measurements and the table must be reproducible.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request [#16](https://github.com/WFS-FEM/WFS-Portal/pull/16) | the folder; the pull request | a46abeb (docs) |
| 1 | the frame: the map of a month with the exposure series as an inset; the measurements of gifski and of magick (time, memory, size), of the frame sources and of the two ways to carry provenance | M: single frames showing the inset, the table, sample animations; Holden decides G1 to G8 | 4700568 (feat), docs |
| 1 | Holden's decisions at checkpoint M (23 Nov 2026): gifski, a closing frame, the inset above the count box, the whole record as its time axis | | |
| 2 | the code: a `gif` kind in `export_spec()` and `export_run()`, the option in the dialog, `scripts/export.R <product> gif <from> <to>`, the package among the Suggests | | dbd3869 (feat), 8ba25c5 (build) |
| 3 | the tests on the fixture product | the suite's count: 1,011 assertions, 0 failed | ac5676d (test) |
| 4 | two sample animations; the dialog in headless Chrome | E: the animations under `figures/` with times and sizes, then Holden's click-through | 4c2b29c (docs) |
| 5 | the root README, this folder's results, the checklist | Holden's review | 4c2b29c (docs) |
| 6 | Holden's click-through (23 Nov 2026: the downloads work in both palettes and over different ranges) and his two changes: the closing frame a choice, not added unless asked; no gray outline around the count box and the exposure inset, in the animation and on the screen | the samples written again, the dialog in headless Chrome with the box, the cache rebuilt under its new keys | a49691a, 1c5a6e9 (feat), 2c80d56 (test), 00c9936 (docs) |
| 7 | Holden's review ("Looks great") and his answers: merge, the outline off the still maps too, the image samples of #2 written again, no provenance embedded in the file | the ten samples under `docs/issue2_part2-exports/figures/`; the merge of pull request #16 | docs |

## Files

| File | What |
|---|---|
| `issue15-gif-animation-plan.md` | the plan as approved on 23 Nov 2026 |
| `measure_gif.R` | the measurements of step 1: every stage in a fresh R process, the frames written once and each encoder run on the same files |
| `gif_measurements.csv` | the table the script writes: one row per frame set and encoder |
| `gif_measurements_env.csv` | the machine and the package versions of the run |
| `inset_cover.csv` | what the inset's box hides of the map, at several sizes, over the record |
| `figures/` | the sample frames and animations approved at the checkpoints |
| `checklist.md` | the verification of the plan's section 7, filled in as the steps complete |
| `hoard/` | the frames and animations of the measurements (gitignored) |

## Results

The sections are in the order of the work. Step 6, at the end, changes two things that steps 1 to 4 describe: the closing frame is added only when asked, and the boxes on the map have no outline.

### Step 1: the frame and the measurements (23 Nov 2026)

Everything below is for Holden's decisions at checkpoint M. The numbers are those of `gif_measurements.csv` and `inset_cover.csv`, written by `Rscript docs/issue15_gif-animation/measure_gif.R` on the Dell (20 logical cores, 15.4 GB; gifski 1.32.0-2, magick 2.9.1 on ImageMagick 6.9.13, ragg 1.5.0; `gif_measurements_env.csv`). The frames and the animations of the run are in the gitignored `hoard/`.

**The frame.** `draw_gif_frame()` (`R/plot_export.R`) draws the map of a month as the cache draws its main panel, and over it the total exposure of every month of the record as a line in a white box, the month of the frame marked by a thick red line. The box has no shading by satellite era and no era legend; `draw_series()` got two arguments for that (`eras`, `lwd_month`) whose defaults draw the app's series as before (the four cached series images, rendered again with the changed function, have the same md5; a test follows in step 3). The inset sits directly above the count box, aligned with its left edge, and takes 40% of the map's width and 22% of its height, the same place and size in every frame.

The inset lies over open Gulf, which is part of the map's domain. At this size its box covers 465 grid cells, and in 16 of the 502 months at least one of them is above zero (at most 150k cells/L). For comparison, the count box at its widest covers 630 cells, with a value above zero in 21 months (at most 71k cells/L). Larger insets hide more: at 58% by 30% a value above zero in 35 months, up to 2.0M cells/L. With the inset in the corner and the count box above it, the numbers are 434 cells and 14 months (at most 67k cells/L).

**The encoder (G1).** Frames drawn at 800 x 713 px, the rainbow palette, a closing frame, 5 frames a second. Each cell: seconds, file size, peak memory of the process.

| months | drawing the frames | gifski | magick | magick, frames optimized |
|---|---|---|---|---|
| 12 (2018) | 0.7 s | 0.3 s, 233 KB, 210 MB | 1.3 s, 400 KB, 414 MB | 1.0 s, 287 KB, 382 MB |
| 120 (Nov 2016 to Oct 2026) | 4.8 s | 2.5 s, 1,108 KB, 229 MB | 12.1 s, 3,317 KB, 1,964 MB | 8.6 s, 1,835 KB, 1,468 MB |
| 502 (the whole record) | 20.6 s | 12.6 s, 4,021 KB, 214 MB | 50.9 s, 13,587 KB, 5,643 MB | 42.8 s, 7,292 KB, 5,297 MB |
| 502, the encoder on two cores | | 28.4 s, 264 MB | | |

The process that draws the frames peaks at 174 to 190 MB; with the product loaded and nothing drawn it holds 144 MB (the run prints it). gifski reads the PNG files one at a time and its memory does not grow with the number of frames; magick holds every frame, and its 5.6 GB for the whole record is more than the 4 GB the hosting plan of #10 lists for the Free plan of Posit Connect Cloud. gifski is also the faster and gives the smaller file at every length.

The colors: the frame of September 2018 has 1,189 distinct colors as a PNG. Read back from the animation it has 673 with gifski (a channel differs by 0.02 of 255 on average, 27 at most), 178 with magick (0.15, 35) and 250 with magick optimized (0.13, 23). By eye the gifski frame and the magick frame look the same at this size (`hoard/look/back_201809_*.png`).

**The frame source (G2).** gifski, 800 px.

| frames from | 120 months | 502 months |
|---|---|---|
| drawn at size, with the inset | 4.8 s (37 ms a frame), GIF 1,108 KB | 20.6 s, GIF 4,021 KB |
| the cached panel read back and scaled, the inset drawn over it | 18.4 s (147 ms a frame), GIF 1,540 KB | 75.5 s, GIF 5,795 KB |
| the cached panels as they are, no inset (the issue's first measurement) | no drawing; GIF 1,542 KB | no drawing; GIF 5,788 KB |

Drawing a frame is four times faster than reading a cached panel back and scaling it, and the GIF is smaller, because a frame drawn at its size has sharp edges where a scaled one has blurred ones. So the cache gives nothing here once the inset is on the frame.

**The frame size (G4).** gifski, 120 months, drawing plus encoding: 600 x 535 px in 4.2 + 1.5 s, 771 KB; 800 x 713 px in 4.8 + 2.5 s, 1,108 KB; 1,200 x 1,070 px in 7.5 + 6.2 s, 1,810 KB (encoder peak 384 MB).

**The provenance (G3).** gifski, 800 px. A closing frame: the 12 months of 2018 are 233 KB, the 120 months 1,108 KB. A strip under every frame: 204 KB and 1,081 KB, and the frame is 800 x 777 px, 64 px taller. The strip is the footer of the image exports, five rows of 5.4 pt text at this width, about 8 px tall. The closing frame prints the same lines at 9.6 pt with the bundle, the palette and the export date.

**How the closing frame is held.** gifski takes one delay for all frames, so the closing frame is passed 15 times; gifski merges the repeats, and the file holds the map frames at 20 hundredths of a second and the closing frame for 20 + 280, that is 3 s. magick takes a delay per frame. Both files loop forever (loop count 0).

**The palette.** The red palette costs the same: 231 KB for 2018, 1,102 KB for 120 months.

**The whole record (E6).** 20.6 s of drawing and 12.6 s of encoding here, 33 s for a file of 4,021 KB; with the encoder confined to two cores, as on the host of #10, 20.6 + 28.4 s. The zips of #2 take about 20 s at their limits.

**Recommendations for checkpoint M.**

| # | question | recommendation after measuring |
|---|---|---|
| G1 | encoder | gifski |
| G2 | frame source | every frame drawn at its size; the cache is not used |
| G3 | provenance | the closing frame: readable text, and the map frames stay the main panel's shape |
| G4 | frame size | 800 x 713 px |
| G5 | frame rate | a Speed select with the app's three play speeds (2, 5, 10 frames a second), 5 preset |
| G6 | loop | forever, the closing frame held 3 s |
| G7 | the inset's place | above the count box, 40% by 22% of the map |
| G8 | the inset's time axis | the whole record |
| E6 | month limit | none, as planned: about half a minute for the whole record here, under the progress bar; measured again on the host in #10 |

**Checks.** The test suite is unchanged: 877 assertions, 0 failed (no test of the new functions yet; they come in step 3, after the decisions).

**Changes to the plan.** The script also measures the encoder on two cores, which the plan did not list.

**Holden's decisions (checkpoint M, 23 Nov 2026).** The encoder is gifski (G1, E4). The provenance is on a closing frame (G3). The inset sits above the count box (G7) and its time axis is the whole record (G8). The rest went ahead as recommended: every frame drawn at its size (G2), 800 x 713 px (G4), a Speed select with the app's three play speeds (G5), a loop without end with the closing frame held 3 s (G6), no month limit (E6).

`measure_gif.R` compares variants that these decisions removed from `R/plot_export.R` (the inset in the corner, the strip under every frame, the inset over the animation's months), so it runs at commit 3ea34a5, where the table was made, and stops with that explanation at later commits.

### Steps 2 and 3: the code and the tests (23 Nov 2026)

**What a request is.** `export_spec(product, "gif", from = "201801", to = "201812", fps = 5, palette = NULL)` (`R/export.R`, through `export_spec_gif()`): a first and a last month, at least two months, a speed of 2, 5 or 10 frames a second, and the palette by name. There is no month limit. What cannot be made is refused with the reason: one month ("An animation needs at least two months"), a reversed range, a month outside the record, another speed ("The speed must be 2, 5 or 10 frames a second"), a palette the product lacks, and an R without gifski ("The animation needs the gifski package, which is not installed here: install.packages("gifski")").

| request | default palette | red palette |
|---|---|---|
| 2018 | `redtide_201801-201812.gif` | `redtide_201801-201812_red.gif` |

The line that says what the download holds: "1 GIF file: the maps of Jan 2018 to Dec 2018, 12 frames and a closing frame, 5 a second, 800 x 713 px", ending ", Red palette" for the red.

**How it is made.** `export_run()` draws every frame into a temporary folder (`draw_gif_frame()`: `draw_panel()`'s main panel, then the inset), draws the closing frame (`draw_gif_credits()`), and `render_gif()` hands the files to `gifski::gifski()`. gifski takes one delay for every frame, so the closing frame is passed for three seconds of repeats, which gifski merges. The file is written beside its final name and renamed; the folder is removed. Nothing reads or writes the cache.

**The dialog.** A fourth choice, "Animation (one GIF of the maps over a range of months)", where gifski is installed (`export_gif_available()`); without it the dialog is as it was. The animation shows the From and To of a range (the same inputs the images use, preset to the year of the month shown), a Speed select (slow, normal, fast: 2, 5, 10 frames a second, normal preset) and the line "One frame a month, each with the exposure series; the animation may cover the whole record." The Months choice, the format and the resolution are the images' and are hidden. The palette choice applies as to the other exports. During a download the progress bar fills its first half with the frames ("frame 7 of 12") and then says "encoding the animation", because gifski reports nothing while it works. `WFS_PORTAL_OPEN=export:gif` opens the dialog on the animation.

**The command line.** `Rscript scripts/export.R redtide gif 201801 201812 [--fps 5] [--palette red] [--out <dir>]`.

**The package.** gifski is among the Suggests of `DESCRIPTION` and the optional packages of `scripts/check_packages.R` (E5).

**Checks.** The test suite: 1,011 assertions, 0 failed (877 before this issue; 464 in `tests/testthat/test-export.R`, 52 in `tests/testthat/test-plot.R`). The tests of the file read the GIF back block by block with a reader in the test file, so they need no package beyond gifski: the signature, 800 x 713 px, the maps at 20 hundredths of a second at 5 a second and 50 at 2, the closing frame held 300, the loop count 0. The frame is compared with the main panel rendered alone: the same pixels outside the inset's box, the red month line inside it at the month of the frame, a white background where the app's series is shaded.

### Step 4: the samples and the dialog in a browser (23 Nov 2026)

**The samples** under `figures/`, written by the command-line script (times and sizes as it prints them, sizes in KB of 1,024 bytes):

| file | command | frames | time | size |
|---|---|---|---|---|
| `redtide_201801-201812.gif` | `Rscript scripts/export.R redtide gif 201801 201812 --out docs/issue15_gif-animation/figures` | 12 and the closing frame | 1.1 s | 233 KB |
| `redtide_201710-201902_red.gif` | `Rscript scripts/export.R redtide gif 201710 201902 --palette red --out docs/issue15_gif-animation/figures` | 17 and the closing frame | 1.3 s | 281 KB |

The whole record from the command line, not kept in the repository: 502 frames in the rainbow at 5 a second, 27.8 s and 4,021 KB; in the red at 10 a second, 37.9 s and 4,014 KB. A GIF carries its export date on the closing frame, so a sample written on another day differs.

**The cache.** After the exports `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date for each palette (2,515 files and 61.6 MB for the rainbow, 1,507 files and 31.2 MB for the red). The pre-render draws the four series images again on every run; with the changed `draw_series()` they have the md5 they had before.

**Checked in a browser.** Headless Chrome 157 in real time against the app with the real product, driven by a temporary page on the app's own origin, as in #2 (`hoard/browser_check/gif_check.html` and its log, gitignored; a one-off check). `figures/dialog_animation.png` is the dialog opened by `WFS_PORTAL_OPEN=export:gif`.

| what was done | what the page showed |
|---|---|
| the app opened, Export clicked | four choices, the last "Animation (one GIF of the maps over a range of months)"; on the map the Months choice and the format show, the range and the Speed do not |
| Animation chosen | "1 GIF file: the maps of Jan 2026 to Oct 2026, 10 frames and a closing frame, 5 a second, 800 x 713 px"; From Jan 2026, To Oct 2026; the Speed select with normal selected; the line that the animation may cover the whole record; the Months choice, the format, the resolution and the year pages' inputs hidden; the download link with its session address, not disabled |
| ArrowLeft and ArrowUp with the dialog open | the month unchanged |
| Speed set to fast | the summary says "10 a second" |
| To set to the month of From | "An animation needs at least two months" in the refused style, the Download button hidden |
| the range set to 2018; the download link fetched inside the app's page | `redtide_201801-201812.gif` (image/gif, 239,004 bytes, GIF89a) in 1.0 s; with Red chosen, the summary ending ", Red palette" and `redtide_201801-201812_red.gif` (236,692 bytes, GIF89a) in 0.9 s |
| the range set to the whole record, Download clicked | "502 frames and a closing frame"; the progress text changing with every frame and ending "encoding the animation"; the notification closed after 37.7 s, the dialog still open |
| back to the map | the summary of the map of the month shown; the Months choice and the format back, the Speed hidden |
| the browser console | no message, in the driven run and in the screenshot run |

Headless Chrome saves no downloaded file, so the names above are what the server sends for the link. The GIF arriving in a browser and playing is Holden's check (checklist item 13).

**For issue #10.** Each stage of the animation peaks near 0.2 GB in its own process (drawing the frames 190 MB with the product loaded, encoding 214 MB, or 264 MB on two cores), and the whole record is half a minute of work on this machine; with two cores the encoding alone took 28.4 s. Whether the host installs gifski depends on `rsconnect::writeManifest()` listing it (the code names it through `requireNamespace()` and `gifski::`); where it is absent the dialog does not offer the animation.

### Step 6: after the click-through, the closing frame as a choice and no outlines (23 Nov 2026)

**Holden's click-through** (checklist item 13, 23 Nov 2026): the GIF downloads work, in both colors and over different date ranges. He asked for two changes.

**1. The closing frame is a choice, and is not added unless asked.** An animation now ends on its last month and starts again at once. The dialog has a box under the Speed select, "Add a closing frame with the data provenance", not ticked when it opens; from the command line it is `--closing`; in the code, `export_spec(..., closing = TRUE)`. The line that says what the download holds reads "12 frames, 5 a second" without the frame and "12 frames and a closing frame, 5 a second" with it. The file name is the same either way. An animation without the closing frame carries no provenance in the file; its name gives the product, the months and the palette.

**2. No gray outline around the count box and the exposure inset.** The style has a new entry, `map.info.border` (a color, or `false` for none), and `config/style/redtide.json` sets it to `false`. `box_border()` (`R/plot_map.R`) reads it; `draw_map()` draws the count box with it and `draw_gif_inset()` the box of the inset. Both boxes keep their white ground. A style without the entry keeps the gray outline, so the plot functions draw as before for an unchanged style and `PLOT_VERSION` stays at 4.

What follows from the style change:

- The cache has new keys, `42c21f97` for the rainbow and `3d4bbc34` for the red (they were `cd591953` and `936fe899`). `Rscript scripts/prerender.R redtide --prune` rebuilt both and removed the old folders: 502 months each, in 73.4 s (2,515 files, 61.5 MB) and 45.5 s (1,507 files, 31.0 MB). The app shows the new panels after a restart.
- The count box belongs to the main panel, which the screen, the animation, the map export and the dashboard export all draw. Its outline is gone in all four. The image samples of #2 under `docs/issue2_part2-exports/figures/` were written again for it (step 7).
- The plan said the cache keys would not change; they did, by Holden's request.

**The samples**, written again (the command, the frames, the time and the size as the script prints them):

| file | command | frames | time | size |
|---|---|---|---|---|
| `redtide_201801-201812.gif` | `Rscript scripts/export.R redtide gif 201801 201812 --out docs/issue15_gif-animation/figures` | 12 | 1.5 s | 180 KB |
| `redtide_201710-201902_red.gif` | `Rscript scripts/export.R redtide gif 201710 201902 --palette red --closing --out docs/issue15_gif-animation/figures` | 17 and the closing frame | 1.7 s | 273 KB |

Not kept in the repository: the whole record without the closing frame, 502 frames, 34.1 s and 3,776 KB; 2018 with the closing frame, 1.4 s and 228 KB. After these exports the pre-render reports 0 months rendered and 502 up to date for each palette.

**Checked in a browser** again, by the driver page of step 4 with the box added (headless Chrome 157, the real product; `figures/dialog_animation.png` taken again):

| what was done | what the page showed |
|---|---|
| Animation chosen | "1 GIF file: the maps of Jan 2026 to Oct 2026, 10 frames, 5 a second, 800 x 713 px"; the box "Add a closing frame with the data provenance" shown, not ticked |
| the range set to 2018; the download link fetched | `redtide_201801-201812.gif` (image/gif, 184,700 bytes, GIF89a) |
| the box ticked; the link fetched | "12 frames and a closing frame, 5 a second"; the same name, 233,831 bytes |
| the box unticked; Red chosen; the link fetched | "12 frames, 5 a second, 800 x 713 px, Red palette"; `redtide_201801-201812_red.gif` (181,993 bytes) |
| To set to the month of From | "An animation needs at least two months", the Download button hidden |
| the whole record, Download clicked | "502 frames, 5 a second"; the progress text ending "encoding the animation"; the notification closed after 32.6 s |
| the browser console | no message |

**Checks.** The test suite: 1,046 assertions, 0 failed (1,011 before these changes; 490 in `tests/testthat/test-export.R`, 61 in `tests/testthat/test-plot.R`). New: a request without the closing frame and the file it makes (the months alone, nothing after them), the box in the dialog and the requests it makes, `box_border()`, and the main panel and the inset with and without an outline (they differ along a thin line and nowhere else).

### Step 7: Holden's review and the merge (23 Nov 2026)

Holden on the samples, the dialog and the map panel sent to him after step 6: "Looks great". His four answers:

- Pull request #16 is merged by a merge commit and the branch deleted.
- The outline stays off the still maps too: the map and the dashboard exports draw the count box as the screen does, as step 6 left them.
- The image samples of #2 are written again: the four maps, the four dashboards at 150 dpi and the two red samples under `docs/issue2_part2-exports/figures/`, by the commands of #2 (129 to 136 KB and 314 to 401 KB). The year-page PDFs have no count box and were left.
- The provenance is not embedded in the GIF file: an animation without the closing frame carries none.

Still outlined in gray, because they were not part of the request: the key-information box and the reports box of the dashboard page, the legend of the samples panel and the era legend of the series.
