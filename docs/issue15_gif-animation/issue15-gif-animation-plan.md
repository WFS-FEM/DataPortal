# WFS-Portal #15: GIF animation over a range of months

Plan of 23 Nov 2026, approved by Holden that day with one addition, the exposure series on every frame (section 1). Copied here at step 0 from the approved plan file. Follows the plan of #2 (`docs/issue2_part2-exports/issue2-part2-exports-plan.md`), whose step 5 this is.

## 1. Context

Issue [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15) is part (c) of #2, split out on 23 Nov 2026 so #2 could close (pull request #9, merged). The images, the year-page PDF, the Export dialog and the palette of an export are on `main` (2ea29d2, 877 assertions). What is missing: the maps of a range of months as one GIF, from the dialog and from `scripts/export.R`, in either palette, with its provenance.

The issue fixes the order: measure first, Holden decides the encoder (E4) and how the animation carries its provenance, then the code. So this plan has one decision checkpoint (M) before any app code is written.

Added by Holden on 23 Nov 2026, at the review of this plan: every frame also carries the total exposure series as an inset in the left corner of the map. A line graph, time on the x-axis, total exposure on the y-axis, the month of the frame marked by a thick red line as the app's series marks it, on a white background (no shading by satellite era, no era legend).

Outcome: `redtide_201801-201812.gif` (and `..._red.gif`) downloads from the dialog and from the command line, each frame the map of a month with the exposure series beside it, and the encoder choice is recorded with the measurements behind it.

One consequence: the frames can no longer be the cached panels as they are, because the inset changes with every month. The frames are drawn when asked, like the other exports, so the GIF does not read or write the cache. This departs from the issue's wording ("built from the cached map frames") and costs drawing time per frame; step 1 measures it.

## 2. What exists (verified 23 Nov 2026)

- Branch `15-exports-gif-animation` is on origin at 2ea29d2 (= `main`); Holden created it. Not checked out locally yet.
- `R/export.R`: `export_spec()` validates a request (what, months, palette, name, label), `export_run()` writes it; `EXPORT_WHAT <- c("map", "dashboard", "pdf")`. Writers write to `<file>.part` and rename. `palette_suffix()`, `palette_note()`, `with_palette()` already carry the palette.
- `R/mod_export.R`: `export_dialog()` (pure tags), `export_request()` (inputs to spec), `mod_export_server()` (download under `withProgress`), the `WFS_PORTAL_OPEN=export[:state]` hook.
- `R/plot_export.R`: `draw_export_map(product, yrmo, footer)`, `footer_layout()`, `draw_footer()`, `draw_closing_page()`. `R/provenance.R`: `export_footer()`, `bundle_line()`, `palette_line()`.
- The cached map frames: `cache/redtide_5min/cd591953/main/` (rainbow) and `936fe899/main/` (red), 502 PNGs each, 1200 x 1070 px at 170 dpi, 22 MB per palette. `cache_month_files()` (`R/cache.R`) returns them and renders a missing one, as the viewer does.
- Installed here: gifski 1.32.0-2 (`gifski(png_files, gif_file, width, height, delay, loop, progress)`: one delay for all frames, reads PNG files), magick 2.9.1 on ImageMagick 6.9.13 (`image_read`, `image_animate`, `image_write`; `image_write_gif()` calls gifski, so it is not a third encoder), ps 1.9.1 (`ps_memory_info()$peak_wset`: the peak memory of a process, native allocations included), ragg, png.
- Hosting (#10): Posit Connect Cloud Free plan, 4 GB memory and 2 CPU as published; the deploy folder carries the cache and a manifest from `rsconnect::writeManifest()`. The memory column of the measurements feeds #10 step H4.

## 3. Decisions

Made in the plan of #2 and kept: **E4** the encoder from measurements of both; **E5** the GIF package among the Suggests, the animation offered only where it is installed; **E6** no month limit; the name `redtide_201801-201812.gif`.

Open, decided by Holden at checkpoint M. My recommendation going in, to be confirmed or overturned by the table:

| # | question | recommendation before measuring |
|---|---|---|
| G1 | encoder (E4) | gifski: reads the PNG files one by one (low memory), no system library; magick holds every frame in memory |
| G2 | frame source | every frame drawn at its size (the main panel as the cache draws it, plus the inset); the cached panel with the inset laid over it is measured beside it, in case it is faster for the whole record |
| G3 | provenance | a closing credits frame (text at a readable size); the strip under every frame is 5.4 pt text, about 7 px tall at 800 px wide |
| G4 | frame size | one size, 800 px wide (the main panel's shape, 800 x 713); 1200 and 600 measured |
| G7 | the inset's place and size | the bottom-left of the map, in the open Gulf directly above the count box and aligned with it, about 40% of the map's width and 22% of its height; a variant with the inset in the corner and the count box above it shown beside it |
| G8 | the inset's time axis | the whole record, as the app's series (the red line shows where the month sits in 1985 to 2026); a variant over the months of the animation shown beside it, since over 12 months the line crosses only 2% of a whole-record axis |
| G5 | frame rate | a "Speed" select in the dialog with the app's three play speeds (2, 5, 10 frames a second), 5 preset |
| G6 | loop | loops forever, the closing frame held about 3 s |

## 4. Steps and checkpoints

Commits split by type, messages ending "(issue #15, step N)". Each checkpoint pauses with evidence.

| step | what | checkpoint and evidence | commits |
|---|---|---|---|
| 0 | `git fetch`, check out `15-exports-gif-animation`; `docs/issue15_gif-animation/` (this plan, `README.md`, `checklist.md`, `.gitignore` for `hoard/` and `*.html`); draft pull request "Exports: GIF animation (closes #15)" | the folder; the PR link | docs |
| 1 | The inset drawing (`draw_series()`'s two arguments and `draw_gif_frame()`, section 6), then the measurements (section 5) | **M**: single frames showing the inset (the two places, the two time axes, both palettes), the table and the sample GIFs to Holden; he decides G1 to G8 | feat (the frame drawing), docs (the script, the CSV, the table) |
| 2 | The code (section 6) | | feat, build |
| 3 | The tests (section 7) | the suite's count, 0 failed | test |
| 4 | Two sample animations by `scripts/export.R`; the dialog in headless Chrome (the recipe of #2: `WFS_PORTAL_OPEN=export:gif`, a screenshot, the download link fetched: name, type, size, `GIF89a`) | **E**: the two GIFs under `figures/` with times and sizes, `figures/dialog_animation.png`; then Holden's click-through (the GIF arrives and plays, both palettes) | docs |
| 5 | Docs: the root README (status line, the Export paragraph, the tests line, the quick-start package list), the issue README results, the checklist; PR ready | Holden reviews; merge by merge commit (ask Holden who merges and deletes the branch) | docs |

## 5. Step 1: the measurements

A tracked script, `docs/issue15_gif-animation/measure_gif.R`, so every number in the README comes from a script the repository runs. It runs each case in a fresh `Rscript` process (a clean memory peak), and writes `gif_measurements.csv` (tracked) and the frames and GIFs to `hoard/` (gitignored). It only reads `cache/`.

The frames of a case are written once as PNG files, then each encoder runs on the same files, so the table separates the time to make the frames from the time to encode them. Per case: seconds for the frames, seconds for the encoding, peak memory (`ps::ps_memory_info()[["peak_wset"]]`), file size, and what a small GIF reader finds in the file (frames, delays, loop, pixel size).

| axis | cases |
|---|---|
| encoder | `gifski::gifski()` from the PNG files; magick (`image_read` > `image_animate` > `image_write`), with and without `optimize` |
| frames | 12 (2018), 120 (Nov 2016 to Oct 2026), 502 (the whole record) |
| width | 1200, 800, 600 px |
| frame source | drawn at size with the inset (`draw_gif_frame()`); the cached panel read back with the inset laid over it; the cached panels alone, without the inset, as the baseline of the issue's first measurement |
| provenance | a closing credits frame; a strip under every frame (`draw_footer()` under the drawn frame) |
| palette | rainbow for all; red for the 12- and 120-frame cases |

Also checked there, because the code depends on it: how each encoder holds the closing frame (gifski has one delay, so the frame is repeated; read the delays back), and how 256 colors per frame render the rainbow's 401 colors (a frame extracted and compared with its PNG by eye). If magick at 502 frames exceeds the machine's memory or five minutes, the row says so and the run stops there.

The time to draw the whole record (502 frames, each a map and the inset) is the number to watch: E6 sets no month limit, and the zips of #2 take about 20 s at their limits. The table reports it and Holden decides whether E6 stands.

Checkpoint M evidence: single frames as PNG for the inset (September 2018 and a quiet month; the inset above the count box and in the corner; the whole-record axis and the animation's months; rainbow and red); the table in the issue README; four sample GIFs (gifski and magick at 12 frames and 800 px; credits frame and strip variants). All sent to Holden as files.

## 6. Step 2: the code (written for the recommendation; adjusted to Holden's decisions at M)

- `R/export.R`
  - `EXPORT_WHAT` gains `"gif"`; constants `EXPORT_GIF <- list(width = 800, fps = c(5, 2, 10), hold_s = 3)`.
  - `export_gif_available()`: `requireNamespace(<encoder>, quietly = TRUE)` (E5).
  - `export_spec_gif(product, from, to, fps)`: months validated as the images are (reuse the record and order messages); refuses one month ("An animation needs at least two months"), an unknown speed, and a missing encoder with the install line; no month limit (E6). Returns `what = "gif"`, `format = "gif"`, `palette`, `months`, `n`, `fps`, `size`, `zip = FALSE`, `name = sprintf("%s_%s-%s%s.gif", id, from, to, palette_suffix(product))`, and a label such as "1 GIF file: the maps of Jan 2018 to Dec 2018, 12 frames and a closing frame, 5 a second, 800 x 713 px, Red palette". `export_spec()` dispatches to it as it does for `"pdf"`.
  - `render_gif(file, frames, width, height, delay)`: the encoder call, written to `<file>.part` and renamed, a failure leaves nothing (the pattern of `render_image()` and `render_pdf()`).
  - `export_run()` gif branch: each frame drawn with `render_image(png)` and `draw_gif_frame()` into a temp folder in the spec's palette, `tick(i)` per frame; the closing frame drawn once; `render_gif()`; the temp folder removed. Nothing reads or writes the cache, as the file's header says of every export.
- `R/plot_series.R`: `draw_series()` gains two arguments whose defaults draw today's series: `eras = TRUE` (FALSE: no shading by era and no era legend, a white background) and `lwd_month = 2` (the width of the month line). The cached series and the dashboard are unchanged, so `PLOT_VERSION` and the cache keys stay.
- `R/plot_export.R`
  - `draw_gif_frame(product, yrmo, footer = NULL, months = NULL)`: `draw_panel(product, "main", yrmo)`, then the inset with `par(fig = , new = TRUE)` placed from the map's plot region: a white box with a thin gray border, `draw_series(..., metric = product$total_column, eras = FALSE, at = yrmo, title = FALSE, lwd_month = )` at small text sizes, a short title ("Total exposure"), the y-axis label of the style ("million cells/L"). `months` limits the time axis to the animation's months when G8 goes that way. A product without a series style gets the map alone.
  - `draw_gif_credits(product, span, footer, date)`: the product and the span of months as the title, the footer's three lines wrapped with `wrap_measured()`, `bundle_line()`, `palette_line()`, the export date. (If Holden chooses the strip instead: `draw_gif_frame()` takes the footer, as `draw_export_map()` does.)
- `R/mod_export.R`
  - `export_dialog()`: a fourth choice, "Animation (one GIF of the maps over a range of months)", only where `export_gif_available()`. The From/To selects show for a range of images or for the animation; the Months radio, Format and Resolution show for the images only; a hint for the animation ("One frame a month; the animation may cover the whole record.") and the Speed select. Existing input ids and their order stay (the tests of #2 assert them).
  - `export_request()`: `what == "gif"` reads the From/To inputs whatever `span` says, and the speed.
  - The hook accepts `export:gif`.
- `scripts/export.R`: `gif <from> <to> [--fps 5] [--palette <name>]`; usage and header comment.
- `www/portal.css`: only if the new row needs a rule.
- build: the encoder among the Suggests in `DESCRIPTION`, the optional list of `R/packages.R` and `scripts/check_packages.R`.

Unchanged: `R/cache.R`, `R/plot_map.R`, `R/style.R`, the style file, `PLOT_VERSION`, the cache keys. The inset is on the GIF only: the image exports, the dashboard and the year pages stay as approved in #2.

## 7. Verification

- Tests on the fixture product (two months, so two frames), in `tests/testthat/test-export.R`, skipped where the encoder is absent. A small GIF reader in the test file walks the blocks (no package): signature, pixel size, frames, delays, loop.
  - the request: the names in both palettes, the label, the refusals (one month, reversed, outside the record, an unknown palette, no encoder), no month limit;
  - the frame (`draw_gif_frame()` rendered with the png package): outside the inset's box the pixels are those of the main panel rendered alone; inside it the background is white with no era color, the line and the red month line are there, and the red line sits at a different place in the frames of the two months;
  - `draw_series()` with its defaults draws what it drew before (the same pixels as a render from `main`'s code path, `eras = TRUE`), and with `eras = FALSE` no era color and no legend;
  - the file: `GIF89a`, the size, the frame count with the closing frame, the delays, the loop; red differs from rainbow; one progress call per frame; a failure leaves no file;
  - the dialog: the fourth choice present only with the encoder, the namespace on its inputs, the request from the range inputs, the download's name and signature on `shiny::testServer`, the `export:gif` hook.
- The whole suite, one run at a time: `"/c/Program Files/R/R-4.5.1/bin/x64/Rscript.exe" -e 'testthat::test_dir("tests/testthat")'`; the count reported (877 before).
- The cache: the md5 of the cached `series_*.png` files is the same before and after a pre-render with the changed `draw_series()`; after the sample exports `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date for each palette.
- The command line: `Rscript scripts/export.R redtide gif 201801 201812` and `... gif 201710 201902 --palette red` write the two samples under `figures/`; the whole record once, for its time and size.
- The browser: headless Chrome as in #2 (the memory note's recipe). The GIF arriving and playing in a real browser is Holden's check.

## 8. Parked

- MP4 or WebM for long ranges (the `av` package is installed here): much smaller files than a GIF of the whole record.
- An animation of the dashboard; a choice of frame size in the dialog; the provenance as a GIF comment block.
- A choice of the inset's metric (the app's series select offers four); the inset on the still map export.

## 9. Working rules (from the plan of #2 and the session notes)

- `WFS-Portal.Rproj` and `.Rbuildignore` are Holden's and are never staged.
- Rscript by its full path; R files edited with the Edit and Write tools; never python.
- Every number in a README or checklist comes from a test, a table or a script that was run.
- Pull requests merge with merge commits, never squash.
- American English; cell counts as 10k, 100k, 1M cells/L.
