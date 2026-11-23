# Issue #15: the GIF animation over a range of months

The maps of a range of months as one GIF, from the Export dialog and from `scripts/export.R`, in either map palette, with its provenance. Each frame is the map of a month with the total exposure series as an inset, the month of the frame marked by a red line (Holden, 23 Nov 2026). Part (c) of issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), split out on 23 Nov 2026. Issue [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15), branch `15-exports-gif-animation`, November 2026. The plan, with the decisions kept from #2 (E4 to E6) and the questions Holden decides from the measurements (G1 to G8), is `issue15-gif-animation-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs. One difference from #2: this folder holds a script, `measure_gif.R`, because the encoder is chosen from measurements and the table must be reproducible.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request [#16](https://github.com/WFS-FEM/WFS-Portal/pull/16) | the folder; the pull request | a46abeb (docs) |
| 1 | the frame: the map of a month with the exposure series as an inset; the measurements of gifski and of magick (time, memory, size), of the frame sources and of the two ways to carry provenance | M: single frames showing the inset, the table, sample animations; Holden decides G1 to G8 | 4700568 (feat), docs |
| 2 | the code: a `gif` kind in `export_spec()` and `export_run()`, the option in the dialog, `scripts/export.R <product> gif <from> <to>`, the package among the Suggests | | |
| 3 | the tests on the fixture product | the suite's count | |
| 4 | two sample animations; the dialog in headless Chrome | E: the animations under `figures/` with times and sizes, then Holden's click-through | |
| 5 | the root README, this folder's results, the checklist | Holden's review | |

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
