# Issue #2 checklist: the exports

The verification of the plan (`issue2-part2-exports-plan.md`, section 6), filled in as the steps complete. "checked" names the evidence (a test count, a file under `figures/`, a headless Chrome page); the items that need a hand on the mouse are Holden's and say so.

| # | item | result |
|---|---|---|
| 1 | The tests pass (`Rscript -e 'testthat::test_dir("tests/testthat")'`; 447 assertions before this issue) | step 1, 19 Nov 2026: 592 assertions, 0 failed (145 in `test-export.R`) |
| 2 | The provenance line carries the bundle commit, the build date, the FWC sample date and the schema version, and agrees with the app's footer | checked (`test-export.R`): the data line of the footer carries the commit, the build date and the sample date, the facts the app's footer shows. The schema version is not on the figure in Holden's wording of 19 Nov 2026; the README of a zip prints it with the bundle |
| 3 | The attribution printed on the exports is the text of `ATTRIBUTION.md` (the quoted paragraphs, no markdown marks) | checked (`test-export.R`): two paragraphs, no markdown marks, printed in the README of a zip (the reports paragraph only with dashboards); a single image carries the three footer lines |
| 4 | A map and a dashboard of one month in PNG, TIFF and JPG: the signature bytes, the pixel size, the footer strip under an unchanged figure | checked (`test-export.R`): the signatures and sizes of the three formats; the exported map pixel-identical to the main panel rendered alone, above its strip; samples under `figures/` |
| 5 | The dashboard export carries the red tide reports of the month as text (E2) | checked: `figures/redtide_dashboard_*.png` (approved by Holden 19 Nov 2026); the page height and the text lines in `test-export.R` |
| 6 | A range of months downloads as one zip: the images and `README.txt`; a range over the cap is refused with its reason | checked (`test-export.R`: the listing, the README, LF endings, the refusal); the 12 maps of 2018: 13 entries, 2.1 s, 1.2 MB; 142 maps refused ("a download of maps holds at most 120 months") |
| 7 | The year pages: one page a year and the attribution page; each map with its month and its exposure line (E3); months without a map say so | |
| 8 | The cache is untouched: the key `cee56863`, the pre-render reports every month up to date, the cached files' md5 unchanged after the exports | step 1, 19 Nov 2026: the key `cee56863`; 0 months rendered, 502 up to date; the 2,515 cached PNG files md5-identical before and after the exports (`cache_info.json`, the pre-render's record of its last run, is rewritten by the check run) |
| 9 | The command-line script reproduces every sample under `figures/` | step 1: the eight images under `figures/` are written by `scripts/export.R redtide map <yrmo>` and `scripts/export.R redtide dashboard <yrmo> --dpi 150` |
| 10 | The Export button opens the dialog preset to the month shown; the download link is enabled; the console is clean (headless Chrome) | |
| 11 | The keyboard does not step the months or toggle play while the dialog is open; opening the dialog pauses play | |
| 12 | Every download from the dialog arrives under its name and opens (map, dashboard, a range, the year pages) | Holden's |
| 13 | The progress bar moves during a 120-month zip | |
| 14 | The GIF (step 5): the encoder chosen from the measurements, the animation over a range, its provenance | |
