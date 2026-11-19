# Issue #2: export visualizations (Part 2 of the portal)

The figures of the viewer as files the user takes away: a month or a range of months as PNG, TIFF or JPG (the map alone or the one-page dashboard), a PDF of year pages with twelve maps each, and, after those work, a GIF animation over a range of months. Every exported figure carries a three-line footer: who made the maps, the data line (the bundle commit, the build date, the FWC sample date, the sources) and the funding. Issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), branch `2-export-visualizations`, pull request [#9](https://github.com/WFS-FEM/WFS-Portal/pull/9), November 2026. The plan, with Holden's decisions of 18 Nov 2026 (E1 to E12), is `issue2-part2-exports-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs; no check script, because the tests live in `tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request | the folder; the pull request | f508c05 (docs) |
| 1 | the images: the footer and the attribution, the map and the dashboard as PNG, TIFF or JPG, a range as a zip, the command-line script, the tests | A (approved 19 Nov 2026): the samples of four months under `figures/`, the wording of the footer, the times and sizes, the cache untouched | 5a67e90 (feat), 0793824 (test), docs |
| 2 | the year pages: twelve maps a page, one page a year, as one PDF | B: the PDF of 2005, 2018 and 2026 and of the whole record | |
| 3 | the dialog: the Export button in the sidebar, the downloads, the keyboard guard | C: the dialog in headless Chrome, then Holden's click-through | |
| 4 | the README, this folder's results, the checklist | D: Holden's review of (a) and (b) | |
| 5 | the GIF: the encoder chosen from measurements, the animation, its option in the dialog | E: the measurements, then two sample animations | |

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
