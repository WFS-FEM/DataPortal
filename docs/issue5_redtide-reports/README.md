# Issue #5: qualitative information from the FWC red tide reports

A monthly record of what FWC said about red tide in its weekly status reports, for every month the viewer shows, built as the dataset `datasets/redtide_reports/` and shown in the application as a per-month panel with every quote verbatim and every source linked. Issue [#5](https://github.com/WFS-FEM/WFS-Portal/issues/5), branch `5-redtide-reports`, November 2026. The plan, with the decisions and the source census of 6 Nov 2026, is `issue5-redtide-reports-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table or a test the repository runs. The dataset's own checks live in `datasets/redtide_reports/checks/` and its tests in `datasets/redtide_reports/tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| N0 | the dataset skeleton and, written ahead of their steps, the whole build (census, fetch, extractors, parsers, dedupe, compile, checks), the weekly workflow, the portal's reader and box, the tests | the folder; the trial chain on nine stored copies; 216 dataset and 441 portal assertions | 30017be docs, 8bd95a2 feat, 0c2d7f2 test |
| N1 | the census of candidate reports per source | `figures/fig_census_candidates.png`: 1,037 FWC page captures on 925 days (2001-2026), 98 red tide bulletins among 2,740 FWC bulletins in the archive's index (the 22 near misses all news releases), 1,563 NOAA bulletins for Florida (2004 to July 2021) | |
| N2 | the fetch and the text extraction into `raw/` | `figures/fig_census_reports.png`: 2,713 stored texts (34 MB); the 41 captures without a report are navigation shells; two captures read by the plain tag stripper | |
| N3 | the parsers, era by era, with fixtures and tests | `checks/parse_summary.csv`: current 99% full, status 95%, regional 94%, midweek 70%; 13 fixture copies, 290 assertions; the 2001-2003 and 2021 page forms added after the first full parse | |
| N4 | dedupe and the monthly compilation; the notes folder with its manifest | 2,241 distinct reports (691 FWC, 1,550 NOAA), 8 with disagreeing copies; 502 months, tiers A 165, B 84, C 37, D 24, pre-2001 192; `data/` 4.3 MB | |
| N5 | the review checks and the audit sample | the regression 16 of 16 bulletins, 71 of 71 county rows; the second extraction 98% (current) to 72% (regional); the cross-check 93% within one class (current) and 150 of 249 months exact (`figures/fig_crosscheck.png`); `checks/audit_sample.csv`, 40 reports | |
| N6 | packaging: README, SCHEMA.md final, the rebuild, the update.R fold, the weekly snapshot workflow | `scripts/update.R redtide_5min --notes` end to end (fetch 2 s, the notes rebuild 65 s, pre-render 8 s, 447 assertions); the link liveness table (2,263 of 2,276 answer); the workflow's manual runs after the merge: one bot commit (b4e8aef, the report of 6 Nov 2026 with its tables and NOAA's text), then none; the first attempt exposed a fresh-runner bug in the fetch index, fixed in 09135a3 | 5929d35 feat, 8c305cf qa, 797181b docs; after the merge 09135a3 feat |
| N7 | static mockups of the panel placements | `figures/mockup_*.png`: the right column under the thumbnails, a full-width row and the sidebar for September 2018 in both layouts; Holden chose the right column in the landscape arrangement (the box beside the series), 7 Nov 2026, and the title "Red tide reports" | |
| N8 | the portal code: the registry names the notes folder and the `notes` panel, the box composed in the right column, the landscape arrangement in both presets, the About paragraph, README | the app in headless Chrome (2100 by 1150, the console clean); 447 portal assertions | |

## Files

| file | what |
|---|---|
| `issue5-redtide-reports-plan.md` | the plan approved on 6 Nov 2026: the decisions, the source census, the notes contract, the steps |
| `checklist.md` | the verification items of the plan's section 9 with their results |
| `figures/` | the census figures and the placement mockups approved at the checkpoints |
| `datasets/redtide_reports/` | the dataset: `README.md`, `SCHEMA.md` (the notes contract), `CITATION.cff`, `R/` (fetch, census, extract, the parsers, dedupe, compile, checks, the cross-check), `scripts/01_census.R` to `05_checks.R`, `snapshot_live.R`, `rebuild.R`, `make_fixtures.R`, `tests/testthat/`, `raw/` (the stored texts), `data/` (the notes folder), `checks/` (the review tables and figures) |
| `.github/workflows/redtide_reports_snapshot.yml` | the weekly snapshot of the live FWC page (decision D5) |
| `R/notes_read.R`, `R/mod_notes.R` | the portal's reader of the notes contract and the notes box |
| `scripts/render_notes_mockup.R` | the static mockups of the box in each placement, from the real cached panels |
| `tests/testthat/test-notes.R`, `tests/testthat/fixtures/mini_notes/` | the portal's tests of the contract and the box, on a small notes folder |

## Results

(written as the steps complete)
