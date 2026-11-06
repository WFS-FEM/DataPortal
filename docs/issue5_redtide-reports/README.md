# Issue #5: qualitative information from the FWC red tide reports

A monthly record of what FWC said about red tide in its weekly status reports, for every month the viewer shows, built as the dataset `datasets/redtide_reports/` and shown in the application as a per-month panel with every quote verbatim and every source linked. Issue [#5](https://github.com/WFS-FEM/WFS-Portal/issues/5), branch `5-redtide-reports`, November 2026. The plan, with the decisions and the source census of 6 Nov 2026, is `issue5-redtide-reports-plan.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table or a test the repository runs. The dataset's own checks live in `datasets/redtide_reports/checks/` and its tests in `datasets/redtide_reports/tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| N0 | the dataset skeleton (README, CITATION.cff placeholders, SCHEMA.md draft, LICENSE, DESCRIPTION, the ignore and attribute rules, the writers, the polite fetcher and the CDX client), this folder with the plan | the folder; a smoke test of the fetcher against the CDX index | (this step) |
| N1 | the census of candidate reports per source | `checks/fig_census_candidates.png`, the counts per source and year, the NCEI years found and missing, the GovDelivery near misses | |
| N2 | the fetch and the text extraction into `raw/` | the retrieved census; ten raw texts beside their sources; the hoard size | |
| N3 | the parsers, era by era, with fixtures and tests | `parse_quality` by era; ten reports beside their parsed rows | |
| N4 | dedupe and the monthly compilation; the notes folder with its manifest | the 17 regression months beside the hand table; the dedupe report | |
| N5 | the review checks and the audit sample | the disagreement list and rate, the cross-check agreement by era, the regression table, the audit sample | |
| N6 | packaging: README, SCHEMA.md final, the rebuild, the update.R fold, the weekly snapshot workflow | the first bot commit from Actions; the update end to end | |
| N7 | static mockups of the panel placements | the screenshots | |
| N8 | the portal code: the notes contract reader, the panel, tests, About and attribution, README | the app; the checklist | |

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
