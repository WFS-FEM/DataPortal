# redtide_reports: Florida red tide status reports, a monthly record from FWC and NOAA bulletins

Status: in construction (WFS-Portal issue #5, started 6 Nov 2026). This folder is a self-contained dataset inside the WFS-Portal repository; it is meant to be split into its own repository, with its history, at version 1.0 and cited through `CITATION.cff`. Nothing in it depends on the portal's code, and the portal reads it only through the folder contract described in `SCHEMA.md`.

## What it is

For every month from January 1985 onward, what the Florida Fish and Wildlife Conservation Commission (FWC, Fish and Wildlife Research Institute) said in its weekly red tide status reports: whether *Karenia brevis* was found and at what concentrations, in which counties, whether fish kills and respiratory irritation were reported, with a verbatim headline sentence and a link to every report and to its archived copy. The NOAA Harmful Algal Bloom Operational Forecast System (HAB-OFS) bulletins are a second, labeled source from October 2004. Nothing is paraphrased: every field is parsed by rule from the stored text and every sentence shown is a quote.

Two tables carry the record, `data/reports.csv` (one row per distinct report) and `data/months.csv` (one row per month, compiled by rule from the reports); `SCHEMA.md` defines them. The stored text of every report sits under `raw/` with a JSON sidecar naming its source URL, its archived copy and its digests.

## Sources

| source | years | what it is |
|---|---|---|
| `fwc_web` | 2001 to present | FWC's "Red Tide Current Status" page (floridamarine.org, research.myfwc.com and myfwc.com over the years), as captured by the Internet Archive's Wayback Machine and, from the start of this dataset, by a weekly snapshot |
| `fwc_govdelivery` | 2013 to present | the same reports sent as email bulletins through FWC's GovDelivery account (public pages) |
| `noaa_habofs` | 2004 to present | NOAA HAB-OFS bulletins for the Florida regions, one PDF per issue, from the NCEI archive |

Reproductions on third-party sites are linked (`data/third_party_links.csv`) and never stored. Months before 2001 carry a fixed note: no FWC status report existed; the FWC sample database is the record for those months.

## How it is built

Five scripts, run from this folder in order (each is resumable and documented at its head): `scripts/01_census.R` (the candidate reports per source), `scripts/02_fetch.R` (the fetch into `hoard/` and the text into `raw/`), `scripts/03_parse.R` (the reports table), `scripts/04_compile.R` (the months table and the manifest), `scripts/05_checks.R` (the review checks, outputs in `checks/`). `scripts/snapshot_live.R` is the weekly snapshot of the live FWC page that GitHub Actions runs; `scripts/rebuild.R` folds new snapshots into the tables. Tests: `Rscript -e 'testthat::test_dir("tests/testthat")'`.

## Review checks

Every build runs `scripts/05_checks.R`, which writes one table per check under `checks/`:

- **Coverage.** Candidates per month and source before the fetch (`census_candidates.csv`, `fig_census_candidates.png`) and stored reports per month after it (`census_reports.csv`, `fig_census_reports.png`); months by coverage tier and year (`tiers_by_year.csv`).
- **Copies.** Every report with more than one copy, and whether the copies' parses agree (`dedupe_groups.csv`).
- **A second extraction.** A bag-of-sentences reading of every FWC report that shares nothing with the era parsers but the vocabularies; the reports where the two disagree on the maximum category, the counties or an impact (`disagreements.csv`, the rate per era in `second_extraction_summary.csv`).
- **The 17-month regression.** The hand-made evidence table of RedTideMaps (frozen in `regression_17month_source.md`) row by row: the bulletin found, its quote verbatim in the stored text, the county ranges and counts, the impacts (`regression_17month.csv`); its third-party copies become `data/third_party_links.csv`.
- **The FWC samples.** For every county clause, the highest category among the FWC samples taken in that county in the week before the report (`crosscheck_counties.csv`, `crosscheck_summary.csv`, `fig_crosscheck.png`), and per month the samples' maximum beside the month's (`crosscheck_months.csv`); the samples are placed in counties by point-in-polygon, offshore points to the nearest county within 40 km (`--crosscheck`; needs `config.local.R`, see `config.local.example.R`).
- **Links.** The HTTP status of every report URL and archived copy (`liveness.csv`, `--liveness`).
- **The audit.** A stratified sample of 40 reports with the stored text beside the parsed fields, for a reading by eye (`audit_sample.csv`, `--audit`).

The results of each check for the current build are written below as the steps complete.

## Layout

```
R/              the functions (fetch, census, extract, parse_*, dedupe, compile, checks, write)
scripts/        the numbered build scripts, the weekly snapshot, the rebuild
tests/testthat/ the tests and their fixtures (texts cut from the stored reports)
raw/            the stored report texts and their sidecars, by source and year
data/           the dataset proper (the notes folder of SCHEMA.md, with manifest.csv)
checks/         the review-check tables and figures
hoard/          fetched bytes (gitignored; rebuilt by 02_fetch.R)
```

## Citation and license

Provisional: see `CITATION.cff`. The scripts are MIT licensed (`LICENSE`); the license of the compiled tables and the author list are settled at version 1.0. The stored FWC text is a Florida public record and the NOAA text a work of the United States Government; this dataset is not an FWC or NOAA product.
