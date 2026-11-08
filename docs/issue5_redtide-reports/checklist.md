# Issue #5 checklist: the red tide reports dataset and its panel

The verification of the plan (`issue5-redtide-reports-plan.md`, section 9), filled in as the steps complete. "checked" names the evidence (a table in `datasets/redtide_reports/checks/`, a test count, a screenshot in `figures/`); the items left to Holden's eyes say so.

| # | item | result |
|---|---|---|
| 1 | The dataset's tests pass from the dataset root (`Rscript -e 'testthat::test_dir("tests/testthat")'`) | checked: 290 assertions, 7 Nov 2026 (13 fixture copies, one or more per page form) |
| 2 | The portal's tests pass with the notes tests (`tests/testthat/test-notes.R`) | checked: 441 assertions, 6 Nov 2026 |
| 3 | The census figures reviewed at checkpoint A (`checks/fig_census_candidates.png`) and B (`checks/fig_census_reports.png`): the counts per source and year as expected from the source survey; the NCEI years found and missing listed | checked: 22 NCEI accessions, 2004 to July 2024, bulletins through July 2021; the FWC page captures 2 to 6 days a year in 2001 to 2004 and 10 to 12 months a year with a capture from 2010; 98 of 2,740 indexed FWC bulletins are red tide status reports |
| 4 | Every stored copy has a sidecar and a text; the raw index (`checks/raw_index.csv`) counts them by source | checked: 2,713 texts with sidecars (1,037 FWC captures, 113 bulletins, 1,563 NOAA) |
| 5 | Parse quality by era against the targets (95% full from 2013 on, 80% for the status and summary eras, best effort with flags for the regional era): `checks/parse_summary.csv` | checked: current 99% and 97% (bulletins), status 95% and 92%, summary 95%, regional 94%, midweek 70% (updates without samples), the six year-less regional headings 2 of 6 |
| 6 | The second extraction's disagreement rate per era (`checks/second_extraction_summary.csv`) and the list reviewed (`checks/disagreements.csv`) | checked: all fields agree for 98% (current), 100% (status, summary), 91% (midweek), 72% (regional); the regional disagreements examined are the second reader's blind spots; 57 rows for Holden's eyes |
| 7 | The regression against the hand-made 17-month table: the 16 bulletins found, their quotes verbatim in the stored text, the county rows and the impacts matched (`checks/regression_17month.csv`); the START, Fly Life and SFWMD rows in `data/third_party_links.csv` | checked: 16 of 16 bulletins, dates and quotes, 71 of 71 county rows, 16 of 16 fish kill and respiratory statements; 13 third-party links |
| 8 | The cross-check against the FWC samples: agreement by era (`checks/crosscheck_summary.csv`, `checks/fig_crosscheck.png`) and per month (`checks/crosscheck_months.csv`) | checked: exact for 69% (current), 78% (status), 86% (regional) of the clauses with samples, within one class for 93%, 92%, 94%; 150 of 249 months exact, 53 within one class, 32 disagree |
| 9 | The links live: `checks/liveness.csv` (report URLs and archived copies) | |
| 10 | Holden's audit of 40 reports returned (`checks/audit_sample.csv`, columns holden_ok and holden_note) | Holden's |
| 11 | The weekly snapshot workflow: a manual run produces one bot commit, a second run none (same report date) | |
| 12 | `Rscript scripts/update.R redtide_5min --notes` runs end to end on the unchanged bundle | |
| 13 | The notes folder verifies against its manifest from the portal (`read_notes()`), and `verify_bundle()` accepts it unchanged | checked: `read_notes("datasets/redtide_reports/data")` at app start, the tests of `test-notes.R` on the fixture folder (a tampered copy refused) |
| 14 | The app with the notes panel in headless Chrome for 2018-09, 2005-10, 1990-09 and the last month: the box shows the quote, the counts and the links; the console clean | checked for the last month in the live app (2100 by 1150, console clean); the four months through the mockup renderer on the real data (`figures/mockup_a1_*.png`) |
| 15 | Every existing panel byte-identical after the change (the cache key unchanged; no style change) | checked: the cache key 9e4b93ef unchanged (no change of the plot code or the style file) |
| 16 | The placement chosen from the mockups (`figures/mockup_*.png`) and the box's wording | Holden's: the right column in the landscape arrangement; the title "Red tide reports" (7 Nov 2026) |
| 17 | The links open the archived page (a capture), the bulletin (GovDelivery) or the PDF (NOAA) in a new tab | Holden's |
