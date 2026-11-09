# WFS-Portal #5: the red tide reports dataset and its panel

Issue: https://github.com/WFS-FEM/WFS-Portal/issues/5 (Holden, 6 Nov 2026). Plan agreed 6 Nov 2026.

## Context

The viewer shows the modeled maps and the FWC samples month by month, but nothing of what FWC said about the bloom at the time. A hand-made table in RedTideMaps (28 report rows over 17 months, 15-16 Oct 2026, no scripts behind it) showed the value of that text for the VIIRS zero months. Holden wants the same information for every month of the record, built with scripted fetches and review checks so it is rigorous, with sources and links, and then shown in the app.

The portal cannot hold extra files inside a fetched bundle folder (the verifier rejects files the manifest does not name and the fetcher replaces the folder), so the dataset gets its own home.

## Decisions (Holden, 6 Nov 2026)

- D1 Home: WFS-Portal, as a self-contained subtree `datasets/redtide_reports/` (its own README, CITATION.cff, SCHEMA.md, LICENSE, DESCRIPTION, R/, scripts/, tests/, raw/, data/, checks/). No file in it sources portal code; the portal reads it only through the notes contract. Split into its own repository with history (`git subtree split`) at version 1.0, then a Zenodo DOI. RedTideMaps stays the maps pipeline.
- D2 Name: `redtide_reports`. Working title "Florida red tide status reports: a monthly record from FWC and NOAA bulletins".
- D3 Sources: FWC status text 2001-2026 primary (page captures from the Wayback Machine, the live govdelivery bulletins, the live page); NOAA HAB-OFS bulletins 2004-2026 as a second source, always labeled NOAA. Months before 2001 carry the fixed note "No FWC status report existed before 2001; the FWC samples are the record for this month." Third-party reproductions (START, Fly Life, SFWMD) are link-only; no third-party text is stored. No complete private archive exists; the public record is scraped.
- D4 Content: two tables, `reports` (one row per distinct report, parsed fields, a verbatim key sentence, URLs and archive copies) and `months` (one row per month compiled BY RULE). No LLM paraphrase is stored. Every sentence shown in the app is a verbatim quote with its link.
- D5 Going forward: a weekly GitHub Actions workflow (Wednesday and Friday nights, US Eastern) snapshots the live FWC status page text (and the three regional table PDFs as text, and the NOAA Gulf forecast page text if it carries the conditions report; checked at N0) into `raw/`, committing to `main` with `[skip ci]` only when the report date or text changed. R throughout (r-lib/actions), never python.
- D6 Citation and licenses: CITATION.cff with placeholders now; authors and the data license (proposed: CC BY 4.0 tables, MIT code, government text noted as public record) decided at version 1.0.
- D7 Review: a 40-report stratified manual audit by Holden (five per stratum: four FWC eras by bloom or no bloom, plus NOAA), beside the automated checks of section 5.
- Routine calls (mine): a report belongs to the month of its report date (its sampling period is stored separately); the month's headline quote is the key sentence of the report that set the month's maximum category, ties to the latest report; `months.csv` is statewide with `month_regions.csv` per region (ec, nw, sw), and the app shows the Gulf coast regions (sw, nw) and names the east coast in one line; era A regional PDF reports are censused and linked, not parsed in version 1; raw text is tracked (about 30-50 MB), fetched bytes stay in a gitignored hoard; UTF-8 without BOM, LF.

## Source census (6 Nov 2026)

| era | source | archived capture days per year (distinct) |
|---|---|---|
| 2001-2009 | `floridamarine.org/features/view_article.asp?id=9670` (FWRI "Red Tide Current Status": "REGIONAL RED TIDE SUMMARIES (August 4, 2006)", then "East Region:", "Northwest Region:", "Southwest Region:"; "MAP OF RED TIDE COUNTS (July 29 - August 4, 2006)" gives the sampling period; links to regional report articles; cp1252) | 2, 5, 6, 5, 25, 13, 8, 6, 2 |
| 2005-2011 | `research.myfwc.com/features/view_article.asp?id=9670` (same page) | 4, 8, 12, 7, 6, 35, 3 |
| 2011-2018 | `myfwc.com/research/redtide/events/status/statewide` | 20, 18, 12, 4, 4, 11, 7, 12 |
| 2013-2026 | `myfwc.com/research/redtide/statewide/` (live; headings "Red Tide Status Update for October 30, 2026", "Current Conditions", "Fish Kills", "Respiratory Irritation", "Forecast"; regional PDFs `/media/<id>/{sw,nw,ec}table<MMDD>.pdf`; the resources page lists four weeks) | 9, 16, 20, 31, 16, 34, 111, 121, 178, 59, 50, 40, 55, 39 |
| 2013-2026 | govdelivery `content.govdelivery.com/accounts/FLFFWCC/bulletins/<hex>` (public, live; titles "Red Tide Report 1.20.17", "Red Tide Report (August 17, 2018)", "Red Tide Status Update for December 29, 2021"; "sent this bulletin at 01/20/2017 03:52 PM EST"; sample counts as words); the listing needs a login; the Wayback index lists 3,917 FLFFWCC URLs of all topics (2013: 24, 2014: 56, 2015: 189, 2016: 49, 2017: 23, 2018: 25, 2019: 293, 2020: 383, 2021: 706, 2022: 633, 2023: 318, 2024: 518, 2025: 552, 2026: 148) | red tide ones found by title |
| 2012-2026 | START `start1.org/red-tide-status/<slug>/` (link-only) | about 136 URLs in the Wayback index |
| 2004-2026 | NOAA HAB-OFS bulletins, one NCEI accession per year (0208634 = 2004, 0160331 = 2008, 0161136 = 2010 with 123 PDFs `HAB20100104_2010001_SFL.pdf`, 0161142 = 2011, 0279229 = 2022, 0279700 = 2023, 0289773 = Jan-May 2024; the rest enumerated through the NCEI geoportal OpenSearch `metadata/geoportal/opensearch?q=...&f=json`); files under `ncei.noaa.gov/data/oceans/archive/arc<NNNN>/<id>/<ver>/data/0-data/bulletin/`; regions SFL, TX, later NWFL, EFL | complete from 2004 |
| 1985-2000 | nothing routine online | the fixed note |

Tools that work from this machine: the CDX API and raw captures (`web.archive.org/web/<ts>id_/<url>`) with curl or R's curl; WebFetch cannot reach web.archive.org. FWC key: background <= 1,000; very low > 1,000-10,000; low > 10,000-100,000; medium > 100,000-1,000,000; high > 1,000,000 cells/L; FWC's bloom criterion is > 100,000 (medium or high). Other facts: the FWC HAB ArcGIS layers and RedTideMaps' `cell_counts/FWC HAB data 19800102-20261021.csv` have no county field (LOCATION is a site name), so the cross-check assigns counties by point-in-polygon (sf 1.0.21 installed); pdftools is not installed locally (`install.packages("pdftools")` brings poppler on Windows); the portal repo is private with Actions enabled.

## 1. The subtree and the notes contract

```
datasets/redtide_reports/
  README.md  CITATION.cff (placeholders)  SCHEMA.md  LICENSE  DESCRIPTION (Imports xml2, curl, jsonlite, pdftools; Suggests sf, testthat)
  .gitattributes (* text eol=lf)   .gitignore (hoard/)
  R/write.R        write_csv_lf, write_json_lf, md5_lf, make_manifest: COPIES of the portal helpers (R/fetch.R), origin noted
  R/fetch.R        polite_get (per-host spacing: Wayback 3 s, govdelivery 1 s, myfwc 1 s, NCEI 0.5 s; 4 tries, backoff 10/30/90 s, Retry-After; UA names the project), hoard index, cdx_captures, wayback_raw_url
  R/census.R       candidates_fwc_web, candidates_govdelivery, candidates_noaa (ncei_habofs_accessions)
  R/extract.R      html_to_text (xml2; charset from header or meta, cp1252 fallback; govdelivery boilerplate cut), pdf_to_text (pdftools)
  R/parse_common.R FL_COUNTIES (county, region), CATEGORIES (not_detected < background < very_low < low < medium < high), NUMBER_WORDS, parse_date_any, split_sentences, find_counties, find_categories, negations, flags
  R/parse_fwri.R (era A 2001-2011)  R/parse_myfwc.R (era B 2011-2018)  R/parse_current.R (era C 2019+)  R/parse_govdelivery.R (wrapper: title date, sent date, body to B or C)  R/parse_noaa.R (date, region, number from the file name; the conditions sentence verbatim; counties; risk words; bloom present)
  R/dedupe.R       identity (publisher, report_date, scope); copies; the preferred copy (longest FWC page capture, else the bulletin)
  R/compile.R      months and month_regions by rule
  R/checks.R       the review checks
  scripts/01_census.R  02_fetch.R  03_parse.R [--new]  04_compile.R  05_checks.R [--liveness --crosscheck --audit --quick]  snapshot_live.R [--tables]  rebuild.R [--incremental]  make_fixtures.R
  tests/testthat/  test-extract, test-parse-<era> x5, test-dedupe, test-compile, test-contract; fixtures/<era>/<name>.txt + .expected.json
  raw/<source>/<yyyy>/<yyyymmdd>_<copy>.txt + .json   (fwc_web: _wb<ts>, _live<yyyymmddHHMM>, _<reg>table; fwc_govdelivery: _gd<hex>; noaa_habofs: HAB<yyyymmdd>_<yyyy><nnn>_<REG>)
  data/            THE NOTES FOLDER (below)
  checks/          tracked CSV and PNG outputs, one per check
  hoard/           gitignored bytes (HTML, PDF, the county polygons, the sample pull), hoard/index.csv
```

Sidecar JSON per raw text: source, url, archive_url, archive_timestamp, fetched_at, http_status, final_url, bytes_raw, sha256_raw, sha256_text, charset, extractor, extractor_version, n_chars (+ report_date, title for live snapshots).

Notes contract, schema `notes 1.0` (a folder of CSV and JSON with `manifest.csv`, verified by the portal's existing `verify_bundle()`, which accepts any folder with a manifest; the same reader serves this folder today, a fetched standalone copy later, or a `notes/` subfolder of a future bundle):

| file | grain | columns |
|---|---|---|
| meta.json | | schema_version "1.0", notes_id, title, version, built_at, months {first, last, n}, sources [{id, label, kind primary/second, home_url, n_reports, date_from, date_to}], counts, citation {cff, doi}, license, provenance {repo, path, parser_versions} |
| months.csv | 198501.. last snapshot month | yrmo, year, month, coverage_tier, n_reports, n_fwc_web, n_fwc_govdelivery, n_noaa, report_dates, report_ids, period_start, period_end, max_category, max_category_report_id, bloom_reported, bloom_statement_any, regions, counties_detected, counties_bloom, fish_kills_any, fish_kill_counties, respiratory_any, respiratory_counties, headline_quote, headline_report_id, noaa_report_ids, noaa_condition_quote, noaa_condition_report_id, note |
| month_regions.csv | yrmo x region (ec, nw, sw) | yrmo, region, n_reports, max_category, counties_detected, counties_bloom, fish_kills_any, fish_kill_counties, respiratory_any, respiratory_counties |
| reports.csv | one per distinct report | report_id (fwc_<yyyymmdd>[_r2], noaa_<yyyymmdd>_<reg>), source, publisher, report_date, title, era, regions, period_start, period_end, period_derived, url, archive_url, archive_timestamp, text_path, text_sha256, n_chars, bloom_statement, bloom_reported, max_category, county_categories (Pinellas:background-low:9;...), counties_detected, fish_kills, fish_kill_counties, respiratory, respiratory_counties, key_sentence, parser, parser_version, parse_quality (full/partial/text_only), parse_flags, n_copies, copy_ids |
| report_counties.csv | report x region x county | report_id, region, county, cat_min, cat_max, n_samples, qualifier, verbatim |
| copies.csv | one per retrieved copy | copy_id, report_id, source, url, archive_url, archive_timestamp, fetched_at, text_path, text_sha256, n_chars, preferred, identical_to_preferred |
| sources.csv | 3 | id, label, short, kind, home_url, note |
| third_party_links.csv | link-only | report_date, yrmo, host, url, note |
| SCHEMA.md, manifest.csv | | file, bytes, md5 (LF md5) |

Vocabularies: yes/no fields `yes | no | not_stated`; `coverage_tier` A (two or more fully parsed FWC reports), B (one FWC report or partial parses), C (NOAA only), D (2001 onward, nothing retrieved), `pre2001`. Flags (semicolon list): no_date, date_from_capture_bound, no_region, county_unparsed:<clause>, number_word_unknown:<w>, category_unparsed, period_derived, title_sent_mismatch, wb_rewritten, stale_page (heading date more than 21 days before the capture), text_short, noaa_scanned_empty.

Compilation rule (written out in SCHEMA.md): month = month of report_date; period_start/end = min/max over the month's FWC reports (explicit first, derived flagged); max_category = ordinal max over FWC reports (NA without one) with its report id; bloom_reported = max_category >= medium; bloom_statement_any from the wording ("persists", "is present", "continues"); county lists are unions; fish_kills_any yes if any yes, no if all that state it say no, else not_stated (same for respiratory); headline_quote = key sentence of the report that set the maximum, ties to the latest, at most 300 characters; the NOAA columns take the latest SFL or NWFL bulletin of the month.

## 2. Census and fetch (scripts 01, 02)

- fwc_web: `cdx_captures()` per page URL with `fl=timestamp,original,digest&filter=statuscode:200&collapse=digest` (identical HTML fetched once); era by URL and date; raw via `id_`, fallback the rewritten capture with the toolbar stripped (flag wb_rewritten). Era A regional report article links recorded as candidates (link-only in v1).
- fwc_govdelivery: CDX `content.govdelivery.com/accounts/FLFFWCC/bulletins/*` collapse=urlkey (3,917); one live GET each (title and body together); keep titles matching `(?i)red[ -]?tide` with `report|status|update|midweek`; near misses to `checks/govdelivery_near_misses.csv`; dead pages fall back to the Wayback copy; sent timestamp parsed.
- noaa_habofs: OpenSearch enumeration of HAB-OFS accessions (Gulf of Mexico / Florida; drop Lake Erie and Texas-only), landing page to the archive folder, highest version, recursive `bulletin/` listing for `.pdf`; SFL, NWFL, EFL kept, TX dropped; the seven known accessions asserted; missing years listed for Holden.
- Outputs: `hoard/candidates_<source>.csv`, `checks/census_candidates.csv` (yrmo x source), `checks/fig_census_candidates.png` (stacked monthly bars 1985-2026 by source + a strip of months with any FWC candidate). After the fetch: `checks/census_reports.csv`, `fig_census_reports.png`, `tiers_by_year.csv`.
- Fetch time (resumable, `--years` to limit): govdelivery about 80 min, FWC captures about 60 min, NOAA about 2,600 PDFs (2-4 GB hoard) about 60 min + pdftools 15 min.

## 3. Parsers (script 03)

`parse_report()` dispatches on source and date. Era A anchors: the summaries heading and the three "Region:" paragraphs, the map period; sentence-level categories, counties, negations ("No Karenia brevis ... detected" = not_detected), fish kill and respiratory sentences. Era B: the bloom statement sentence, "In Southwest/Northwest/Northeast Florida, ...", the clause grammar "<cat> to <cat> concentrations in <number word> samples collected from <County> County" split on ";", "over the past week" = derived period. Era C: by heading; "Bloom concentrations (>100,000 cells/liter) were (not) observed" sets bloom_statement. govdelivery: title date and sent date both kept (flag title_sent_mismatch, the 2.7.17 case). NOAA: date, region, number from the file name asserted against the text; conditions sentence verbatim; counties; risk words; bloom present. Longest-match categories ("very low" before "low"); number words one to forty and "a sample"; qualifiers offshore/alongshore/inshore. Parser version constants per era, written per row. Targets: 95% full for 2013 onward, 80% for era B, best effort with flags for era A.

Tests: fixtures cut by `make_fixtures.R` from the hoard (three or four per era plus edge cases: a not-detected week, a title/sent mismatch, a stale capture, a scanned NOAA PDF), `.expected.json` written once and reviewed by hand; `test-compile.R` on synthetic rows (two reports in a month, the max report's headline, the pre-2001 note, a tier D month); `test-contract.R` (the manifest verifies, the schema, the 16 bulletin rows of the regression).

## 4. Dedupe and compile (script 04)

Report identity (publisher, report_date, scope: statewide for FWC, region for NOAA); every retrieved copy is a `copies.csv` row; identical by text_sha256; preferred = the FWC page capture with the longest text for that date, else the bulletin (the 2016-04-29 case). `checks/dedupe_groups.csv`. Then `data/` with its manifest.

## 5. Review checks (script 05, outputs in checks/)

| check | method | output |
|---|---|---|
| coverage census | candidates and parsed reports per month per source; tiers by year | census_*.csv, fig_census_*.png, tiers_by_year.csv |
| dedupe | groups, identical copies, the preferred copy and why | dedupe_groups.csv |
| second independent extraction | a bag-of-sentences extractor that never calls the era parsers (categories from the sentence a county sits in; keywords with negation; max category over all category words); disagreements on max_category, fish_kills, respiratory, counties_detected | disagreements.csv, rate per era in the README |
| cross-check against the FWC samples | samples from RedTideMaps' `cell_counts/FWC HAB data *.csv` when config/local.R names redtidemaps_dir, else the six ArcGIS layers pulled into the hoard; county by point-in-polygon (sf, Census cb_2023 counties, STATEFP 12), offshore points to the nearest county within 40 km labeled offshore; for each report_counties row the samples' max category in [report_date - 7, report_date]; exact / within one class / disagree; per month the samples' max vs months$max_category | crosscheck_counties.csv, crosscheck_summary.csv, fig_crosscheck.png |
| URL and archive liveness | HEAD then GET on url and archive_url, non-fatal, `--liveness` (about an hour) | liveness.csv |
| 17-month regression | the 28 hand rows encoded in checks/regression_17month_expected.csv; each matched to a report_id (govdelivery id; page capture date; else the nearest capture in the month, recorded), the quote found verbatim in the stored text, fields equal; START/Fly Life/SFWMD rows land in third_party_links.csv | regression_17month.csv (16 of 16 bulletins expected) |
| manual audit (D7) | 40 reports, stratified, seed fixed; text path beside parsed fields; columns holden_ok, holden_note | audit_sample.csv, committed after Holden's pass |

## 6. Weekly snapshot and the monthly fold (D5)

`.github/workflows/redtide_reports_snapshot.yml`: `schedule: cron "0 4 * * 4,6"` (Thu and Sat 04:00 UTC) + workflow_dispatch; permissions contents: write; concurrency group; steps checkout, r-lib/actions/setup-r@v2, setup-r-dependencies@v2 (working-directory datasets/redtide_reports), `Rscript datasets/redtide_reports/scripts/snapshot_live.R --tables`, `git add datasets/redtide_reports/raw`, commit only if staged changes (`data: FWC status page snapshot <date> (report of <report_date>) [skip ci]`), push to main. `snapshot_live.R`: fetch, extract, parse the heading date; same date and same sha256_text: nothing; new date: `<yyyymmdd>_live<stamp>.txt` + sidecar; same date, different text: `_r2`; `--tables` adds the three regional PDFs as text; the NOAA Gulf forecast page text if N0 confirms it carries the conditions report. Exit non-zero only on a fetch failure.

`scripts/update.R <bundle_id> [--notes]` gains a step after the fetch: `run("notes", c("datasets/redtide_reports/scripts/rebuild.R", "--incremental"))` (03 --new, 04, 05 --quick) and prints a second commit line `data: redtide_reports <version> (reports through <date>)`.

## 7. Portal integration

- `R/product.R`: `product_def(..., notes = NULL)` (one string or NULL), `"notes"` added to the known panels; `make_product()` sets `p$notes <- read_notes(file.path(root, def$notes))` or NULL and drops "notes" from panels when NULL (the samples precedent, line 80); `p$source` gains notes_version, notes_built_at.
- `config/products.R`: panels + "notes", `notes = "datasets/redtide_reports/data"`.
- `R/notes_read.R` (new, pure): `read_notes(dir, verify = TRUE)` (required files, `verify_bundle(dir)`, `check_notes_schema(dir, major = 1)` mirroring `check_schema()`, yrmo as character); `notes_for_month(notes, yrmo)`; `notes_lines(notes, yrmo)` returns (key, value, links) shared by the module and the tests.
- `R/mod_notes.R` (new): `mod_notes_ui(id)` = `uiOutput(ns("box"), class = "dash-notes")`; `mod_notes_server(id, product, month)` renders on `month$yrmo()` (the throttled `shown` that mod_product_server passes to mod_info_server): header "FWC red tide reports, September 2018: 5 reports (Sep 7, 14, 19, 21, 28)" via month_name()/fmt_n(); the headline quote with its report link; key lines Max category, Bloom reported, Counties, Fish kills, Respiratory irritation in the `.info-key` style; "Second source: NOAA HAB-OFS, n bulletins" with the condition quote and link; "Sources": one link per report (date text, href url, archive link in the title) and the link-only pointers labeled as reproductions; `tags$a(target = "_blank", rel = "noopener")`; the pre-2001 and tier D texts as fixed lines so the box keeps its height. Text through renderUI as mod_info does, no send_panel.
- `www/portal.css`: `.dash-notes { display: block; border: 1px solid #999; padding: .4rem .7rem; font-size: clamp(.8rem, 1.45vh, 1.05rem); line-height: 1.3; overflow-y: auto; }` + the placement's height.
- Placement decided at the mockup checkpoint (N7): `scripts/render_notes_mockup.R` writes static HTML for 2018-09, 2017-01, 2005-10, 1990-09, 2026-10, screenshotted with headless Chrome into `docs/issue5_redtide-reports/figures/`. Options: (a') inside `.dash-side` under the thumbnails in portrait and beside the series in landscape (recommended first); (a) a fourth full-width grid row; (b) a sidebar section; (c) a "Reports" nav tab with the whole months table (htmltools), the shown month highlighted, row click through the shared `jump` (follow-up N9).
- Tests: `tests/testthat/fixtures/mini_notes/` from `fixtures/make_mini_notes.R` (199009 pre-2001; 202401 two FWC reports + one NOAA; 202402 tier D; a manifest); `test-notes_read.R`; `test-modules.R` (the box composes when the panel is named; HTML carries the quote, the `target="_blank"` link, the count; the tier D text; app_ui carries the box id); `test-product.R` (notes = NULL drops the panel; a missing folder stops clearly); the real dataset under `skip_if_not(dir.exists(...))`.
- Docs: README (the app, data flow, monthly update, repository layout with datasets/, tests), `docs/issue5_redtide-reports/` (README with the step table and results, this plan, checklist.md, figures/, .gitignore hoard/ and issue5-*-comment.md), ATTRIBUTION.md and `R/about.R`: "Red tide status reports: Florida Fish and Wildlife Conservation Commission, Fish and Wildlife Research Institute, weekly red tide status reports (2001 to present), retrieved from myfwc.com, FWC's GovDelivery bulletins and the Internet Archive's Wayback Machine; second source: NOAA National Ocean Service, Harmful Algal Bloom Operational Forecast System bulletins (2004 to present), NCEI accessions. Compiled by rule, quotes verbatim, in the dataset redtide_reports <version>; not an FWC or NOAA product." plus a Data list item (version, build date, reports, months, schema notes 1.0); the footer gains " . reports <version>".

## 8. Steps and checkpoints

Branch `5-redtide-reports` from main (3a3f46a); draft PR "Red tide reports dataset and panel (closes #5)"; pause with evidence before each commit; commits split feat / test / docs / data / config, each ending "(issue #5...)". American English; the issue README in first person where Holden signs.

| step | what | evidence at the checkpoint | effort |
|---|---|---|---|
| N0 | subtree skeleton (README stub, CITATION.cff placeholders, SCHEMA.md draft, DESCRIPTION, LICENSE, .gitattributes, .gitignore, R/write.R, R/fetch.R), `install.packages("pdftools")`, docs folder with this plan; check the NOAA forecast page for a conditions text | the folder; the plan copy | 0.5 d |
| N1 | census: 01_census.R, the three candidate lists, table and figure | A: fig_census_candidates.png, counts per source and year, NCEI years found and missing, govdelivery near misses | 1.5 d + 1.5 h fetch |
| N2 | fetch and extraction: 02_fetch.R, raw/ written, census_reports | B: the retrieved census; ten raw texts beside their sources; hoard size | 1 d + 3 h fetch |
| N3 | parsers era by era with fixtures and tests; 03_parse.R; flag summary | C: parse_quality by era against the targets; ten reports beside their parsed rows | 3-4 d |
| N4 | dedupe and compile: 04_compile.R, data/ with manifest; the regression table encoded | D: months.csv rows of the 17 regression months beside the hand table; the dedupe report | 1 d |
| N5 | review checks: second extraction, county assignment and cross-check, liveness, regression, the audit sample | E: disagreement list and rate, cross-check agreement by era, regression_17month.csv (16 of 16), audit_sample.csv handed to Holden | 2 d + 1 h |
| N6 | packaging: README, SCHEMA.md final, rebuild.R, the update.R fold, the workflow with a workflow_dispatch dry run, tag `redtide_reports-v0.9` (v1.0 after Holden's audit and the citation decision) | F: the first bot commit from Actions; `update.R --notes` end to end | 1 d |
| N7 | static mockups of the placements | G: Holden picks a placement | 0.5 d |
| N8 | portal code: product_def(notes), notes_read.R, mod_notes.R, CSS, fixture notes, tests, About and attribution, README and docs, headless Chrome check | H: Holden's run; the checklist | 1.5 d |
| N9 (optional) | the "Reports" tab | the tab | 1 d |

About 12-14 working days plus about five hours of unattended fetching. The census comes first because its figure decides how much of eras A and B exists at all.

## 9. Verification

- Dataset: `Rscript -e 'testthat::test_dir("datasets/redtide_reports/tests/testthat")'` from the subtree root (fixtures per era, compile rule, contract); `05_checks.R` outputs reviewed at E; the regression check must match all 16 bulletin rows of the hand table; the audit sample returned by Holden.
- Portal: `Rscript -e 'testthat::test_dir("tests/testthat")'` (387 assertions today, plus the notes tests); the app started with `Rscript -e "shiny::runApp('.', port = 8767, launch.browser = FALSE)"` and checked with headless Chrome (screenshot, --dump-dom, console clean) for 2018-09, 2005-10, 1990-09 and the last month; every existing panel byte-identical (cache key unchanged: no style change).
- Workflow: a workflow_dispatch run that produces one bot commit, then a second run that produces none (same report date).
- `scripts/update.R redtide_5min --notes` end to end on the unchanged bundle.

## 10. Risks

Wayback rate limits and missing `id_` captures (spacing, backoff, resumable hoard, rewritten fallback flagged); thin captures before 2013 (NOAA fills, labeled; tiers carry the uncertainty into the app); govdelivery deleted or mistitled bulletins (Wayback fallback, near-miss list); free narrative in era A (date, region, key sentence and a max category where named; flags elsewhere); NCEI layouts differ by year and early PDFs may be scanned (flagged, no OCR in v1); 2-4 GB of PDFs never enter git; cp1252 pages decoded by the declared charset; Actions minutes on a private repo (5-10 a week with caching); Zenodo needs a public repository (the split at v1.0); the split stays possible only while the subtree never references portal files.

## Parked notes

- A request to FWRI's HAB group for their archive of weekly reports since 2001 (would fill eras A and B; a labeled import slot exists).
- The Zenodo DOI, authors and the data license at version 1.0 (D6).
- The "Reports" tab (N9); an OCR pass for scanned NOAA PDFs; era A regional report PDFs parsed; the east coast in the app.
- RedTideMaps parked items from #23 remain (zero the Atlantic box in the delivered maps, stop writing placeholder months, schedule the monthly run, a 15-arcmin bundle).
