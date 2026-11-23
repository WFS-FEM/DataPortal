# Issue #15: the GIF animation over a range of months

The maps of a range of months as one GIF, from the Export dialog and from `scripts/export.R`, in either map palette, with its provenance. Each frame is the map of a month with the total exposure series as an inset, the month of the frame marked by a red line (Holden, 23 Nov 2026). Part (c) of issue [#2](https://github.com/WFS-FEM/WFS-Portal/issues/2), split out on 23 Nov 2026. Issue [#15](https://github.com/WFS-FEM/WFS-Portal/issues/15), branch `15-exports-gif-animation`, November 2026. The plan, with the decisions kept from #2 (E4 to E6) and the questions Holden decides from the measurements (G1 to G8), is `issue15-gif-animation-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs. One difference from #2: this folder holds a script, `measure_gif.R`, because the encoder is chosen from measurements and the table must be reproducible.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), this folder with the plan, the draft pull request | the folder; the pull request | this commit (docs) |
| 1 | the frame: the map of a month with the exposure series as an inset; the measurements of gifski and of magick (time, memory, size), of the frame sources and of the two ways to carry provenance | M: single frames showing the inset, the table, sample animations; Holden decides G1 to G8 | |
| 2 | the code: a `gif` kind in `export_spec()` and `export_run()`, the option in the dialog, `scripts/export.R <product> gif <from> <to>`, the package among the Suggests | | |
| 3 | the tests on the fixture product | the suite's count | |
| 4 | two sample animations; the dialog in headless Chrome | E: the animations under `figures/` with times and sizes, then Holden's click-through | |
| 5 | the root README, this folder's results, the checklist | Holden's review | |

## Files

| File | What |
|---|---|
| `issue15-gif-animation-plan.md` | the plan as approved on 23 Nov 2026 |
| `measure_gif.R` | the measurements of step 1 (added in step 1) |
| `gif_measurements.csv` | the table the script writes (added in step 1) |
| `figures/` | the sample frames and animations approved at the checkpoints |
| `checklist.md` | the verification of the plan's section 7, filled in as the steps complete |
| `hoard/` | the frames and animations of the measurements (gitignored) |

## Results

Filled in as the steps complete.
