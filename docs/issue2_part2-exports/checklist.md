# Issue #2 checklist: the exports

The verification of the plan (`issue2-part2-exports-plan.md`, section 6), filled in as the steps complete. "checked" names the evidence (a test count, a file under `figures/`, a headless Chrome page); the items that need a hand on the mouse are Holden's and say so.

| # | item | result |
|---|---|---|
| 1 | The tests pass (`Rscript -e 'testthat::test_dir("tests/testthat")'`; 447 assertions before this issue) | |
| 2 | The provenance line carries the bundle commit, the build date, the FWC sample date and the schema version, and agrees with the app's footer | |
| 3 | The attribution printed on the exports is the text of `ATTRIBUTION.md` (the quoted paragraphs, no markdown marks) | |
| 4 | A map and a dashboard of one month in PNG, TIFF and JPG: the signature bytes, the pixel size, the footer strip under an unchanged figure | |
| 5 | The dashboard export carries the red tide reports of the month as text (E2) | |
| 6 | A range of months downloads as one zip: the images and `README.txt`; a range over the cap is refused with its reason | |
| 7 | The year pages: one page a year and the attribution page; each map with its month and its exposure line (E3); months without a map say so | |
| 8 | The cache is untouched: the key `cee56863`, the pre-render reports every month up to date, the cached files' md5 unchanged after the exports | |
| 9 | The command-line script reproduces every sample under `figures/` | |
| 10 | The Export button opens the dialog preset to the month shown; the download link is enabled; the console is clean (headless Chrome) | |
| 11 | The keyboard does not step the months or toggle play while the dialog is open; opening the dialog pauses play | |
| 12 | Every download from the dialog arrives under its name and opens (map, dashboard, a range, the year pages) | Holden's |
| 13 | The progress bar moves during a 120-month zip | |
| 14 | The GIF (step 5): the encoder chosen from the measurements, the animation over a range, its provenance | |
