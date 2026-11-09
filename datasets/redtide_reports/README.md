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

## Results of the build of 7 November 2026 (version 0.9.0)

**Stored copies.** 1,037 captures of FWC's status page (every capture the Wayback Machine holds of its four addresses, April 2001 to October 2026; two of them read by the plain tag stripper because libxml2 refuses them), 113 GovDelivery bulletins (98 found in the archive's index and 16 known from the hand-made evidence table, one of them in both), and 1,563 NOAA HAB-OFS bulletins for the Florida regions (January 2004 to July 2021, when NOAA's bulletin series ended with its forecast redesign). The archive's index lists 2,740 FWC bulletins, almost all news releases; the 22 titles the filter set aside for a look are all news releases too. 41 captures hold no report: navigation shells of the old page address after the content moved, and one page of links only.

**Reports.** 2,729 report texts parsed from 2,672 copies (a capture can hold a midweek update beside the Friday report), 2,241 distinct reports: 691 FWC (381 in the current format, 103 status, 12 summary, 1 report, 153 regional, 6 regional with a year-less heading, 35 midweek) and 1,550 NOAA. 279 FWC reports have more than one copy; the copies' parses disagree for 8 (`checks/dedupe_groups.csv`). Parse quality: 99% of the current-format pages and 97% of the bulletins full; 95% of the status era; 94% of the regional era; 70% of the midweek updates (the rest are updates that say no samples were received, with no concentration to parse); 2 of 6 of the year-less regional headings.

**Months.** 502 months, January 1985 to October 2026: 165 of tier A (two or more fully parsed FWC reports), 84 of tier B, 37 with NOAA bulletins only (tier C), 24 with nothing retrieved (tier D: 23 in 2001 to 2003, when the archive holds few captures, and September 2026), and 192 before 2001.

**The review checks.** The second extraction agrees with the parsers on every field for 98% of the current-format reports, 100% of the status and summary eras, 91% of the midweek updates and 72% of the regional era; the regional disagreements examined are the second reader's blind spots (a sentence that mixes a negation with a finding, "No Karenia brevis" after a region prefix), not the parser's (`checks/disagreements.csv`, 57 rows). The 17-month regression finds all 16 bulletins of the hand table, their quotes verbatim in the stored text, 71 of 71 county rows with the same ranges and counts, and the same fish kill and respiratory irritation statements (`checks/regression_17month.csv`); its 13 third-party copies are `data/third_party_links.csv`. Against the FWC samples of the week before each report, the county clauses agree exactly for 69% (current format), 78% (status), 86% (regional) of the clauses with samples, and within one class for 93%, 92% and 94% (`checks/crosscheck_summary.csv`, `checks/fig_crosscheck.png`); over the 249 months with FWC reports, the samples' statewide maximum equals the month's in 150, is within one class in 53 more, and disagrees in 32 (`checks/crosscheck_months.csv`). The audit sample of 40 reports awaits its reading (`checks/audit_sample.csv`). The link liveness check (7 to 9 November 2026, `checks/liveness.csv`) found 2,263 of 2,276 addresses answering: every NOAA PDF (1,550), every bulletin page (70) and 635 of the 638 archived copies; three archived bulletin pages answer 404 while their live bulletins answer; of the ten addresses the status page had over the years, the two of floridamarine.org are gone, research.myfwc.com does not answer, and the seven myfwc.com addresses refuse automated requests (522) although the live page is served to the fetcher and to browsers. The viewer links a page capture at its archived copy, so none of these touch a link it shows.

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
