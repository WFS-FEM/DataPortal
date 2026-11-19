# Issue #2: export visualizations (Part 2 of the portal)

The figures of the viewer as files the user takes away: a month or a range of months as PNG, TIFF or JPG (the map alone or the one-page dashboard), a PDF of year pages with twelve maps each, and, after those work, a GIF animation over a range of months. Every export carries a provenance line (the bundle commit, the build date, the FWC sample date, the schema version). Issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), branch `2-export-visualizations`, November 2026. The plan, with Holden's decisions of 18 Nov 2026 (E1 to E12), is `issue2-part2-exports-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table or a test the repository runs; no check script, because the tests live in `tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request | the folder; the pull request | this commit (docs) |
| 1 | the images: the provenance line and the attribution, the footer, the map and the dashboard as PNG, TIFF or JPG, a range as a zip, the command-line script, the tests | A: the samples of four months under `figures/`, the wording of the provenance line and the credit, the times and sizes, the cache untouched | |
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

Filled in as the steps complete.
