# Issue #5 checklist: the red tide reports dataset and its panel

The verification of the plan (`issue5-redtide-reports-plan.md`, section 9), filled in as the steps complete. "checked" names the evidence (a table in `datasets/redtide_reports/checks/`, a test count, a screenshot in `figures/`); the items left to Holden's eyes say so.

| # | item | result |
|---|---|---|
| 1 | The dataset's tests pass from the dataset root (`Rscript -e 'testthat::test_dir("tests/testthat")'`) | |
| 2 | The portal's tests pass with the notes tests (`tests/testthat/test-notes.R`) | |
| 3 | The census figures reviewed at checkpoint A (`checks/fig_census_candidates.png`) and B (`checks/fig_census_reports.png`): the counts per source and year as expected from the source survey; the NCEI years found and missing listed | |
| 4 | Every stored copy has a sidecar and a text; the raw index (`checks/raw_index.csv`) counts them by source | |
| 5 | Parse quality by era against the targets (95% full from 2013 on, 80% for the status and summary eras, best effort with flags for the regional era): `checks/parse_summary.csv` | |
| 6 | The second extraction's disagreement rate per era (`checks/second_extraction_summary.csv`) and the list reviewed (`checks/disagreements.csv`) | |
| 7 | The regression against the hand-made 17-month table: the 16 bulletins found, their quotes verbatim in the stored text, the county rows and the impacts matched (`checks/regression_17month.csv`); the START, Fly Life and SFWMD rows in `data/third_party_links.csv` | |
| 8 | The cross-check against the FWC samples: agreement by era (`checks/crosscheck_summary.csv`, `checks/fig_crosscheck.png`) and per month (`checks/crosscheck_months.csv`) | |
| 9 | The links live: `checks/liveness.csv` (report URLs and archived copies) | |
| 10 | Holden's audit of 40 reports returned (`checks/audit_sample.csv`, columns holden_ok and holden_note) | Holden's |
| 11 | The weekly snapshot workflow: a manual run produces one bot commit, a second run none (same report date) | |
| 12 | `Rscript scripts/update.R redtide_5min --notes` runs end to end on the unchanged bundle | |
| 13 | The notes folder verifies against its manifest from the portal (`read_notes()`), and `verify_bundle()` accepts it unchanged | |
| 14 | The app with the notes panel in headless Chrome for 2018-09, 2005-10, 1990-09 and the last month: the box shows the quote, the counts and the links; the console clean | |
| 15 | Every existing panel byte-identical after the change (the cache key unchanged; no style change) | |
| 16 | The placement chosen from the mockups (`figures/mockup_*.png`) and the box's wording | Holden's |
| 17 | The links open the archived page (a capture), the bulletin (GovDelivery) or the PDF (NOAA) in a new tab | Holden's |
