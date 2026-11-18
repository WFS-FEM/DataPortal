# The redtide_reports dataset: schema `notes 1.0` (draft of 6 Nov 2026)

The folder `data/` is the dataset proper. It follows a small contract, the *notes folder*, that the WFS-Portal viewer reads for any product: a folder of CSV and JSON files with a `manifest.csv`, one row per month in `months.csv`, the sources behind each month in further tables. The same reader serves this folder inside the portal today, a copy fetched from a standalone repository later, or a `notes/` subfolder of a data bundle.

Conventions: UTF-8 without BOM, LF line ends; CSV with a header row, `NA` for missing values, `yrmo` as the character `YYYYMM`, dates as ISO `YYYY-MM-DD`, list columns as semicolon-separated values with no spaces around the semicolons (`Pinellas;Lee`); deterministic row order (as stated per table) and column order (as listed); `manifest.csv` lists every other file with its byte count and the md5 of its LF bytes, in radix order of the paths.

## Files

| file | grain and order | purpose |
|---|---|---|
| `meta.json` | one object | identity, version, coverage, sources, counts, citation, provenance |
| `months.csv` | one row per month, `198501` to the last snapshot month, ascending | the monthly record compiled by rule |
| `month_regions.csv` | one row per month and FWC region (`ec`, `nw`, `sw`), ascending by `yrmo` then region | the same rollup per region |
| `reports.csv` | one row per distinct report, ascending by `report_date` then `report_id` | every report with its parsed fields and its verbatim key sentence |
| `report_counties.csv` | one row per report, region and county, in the report's order | the county clauses of each report |
| `copies.csv` | one row per retrieved copy of a report, ascending by `report_id` then `fetched_at` | where each copy came from, which copy is the preferred text |
| `sources.csv` | one row per source id | the three sources |
| `third_party_links.csv` | one row per link, ascending by `report_date` | reproductions on third-party sites, link only |
| `SCHEMA.md` | | this file |
| `manifest.csv` | `file, bytes, md5` | the manifest |

## meta.json

`schema_version` ("1.0"), `notes_id` ("redtide_reports"), `title`, `version` (the dataset version, semantic), `built_at` (ISO timestamp), `months` {`first`, `last`, `n`}, `sources` [ {`id`, `label`, `kind` ("primary" or "second"), `home_url`, `n_reports`, `date_from`, `date_to`} ], `counts` {`n_reports`, `n_copies`, `n_months_with_fwc`, `n_months_noaa_only`, `n_months_gap`}, `citation` {`cff` (path), `doi` (null until minted)}, `license`, `provenance` {`repo`, `path`, `commit` (when known), `parser_versions` {era: version}}.

## months.csv

| column | type | meaning |
|---|---|---|
| `yrmo`, `year`, `month` | chr, int, int | the month |
| `coverage_tier` | chr | `A` two or more fully parsed FWC reports; `B` one FWC report, or partial parses only; `C` NOAA bulletins only; `D` 2001 onward and nothing retrieved; `pre2001` |
| `n_reports`, `n_fwc_web`, `n_fwc_govdelivery`, `n_noaa` | int | reports of the month by source (`n_reports` counts distinct reports, FWC and NOAA) |
| `report_dates`, `report_ids` | list | the FWC reports of the month, ascending |
| `period_start`, `period_end` | date | the earliest start and latest end of the sampling periods the FWC reports state or imply |
| `max_category`, `max_category_report_id` | chr | the highest concentration category any FWC report of the month names, and the report that named it |
| `bloom_reported` | chr | `yes` when `max_category` is `medium` or `high` (FWC's bloom criterion, above 100,000 cells/L); `no` when lower; `NA` without an FWC report |
| `bloom_statement_any` | chr | `yes` when any FWC report's wording says a bloom persists, continues or is present; kept apart from `bloom_reported` because the two disagree in older reports |
| `regions` | list | the regions the FWC reports of the month cover |
| `counties_detected`, `counties_bloom` | list | counties where *K. brevis* was reported at any concentration, and at medium or high |
| `fish_kills_any`, `fish_kill_counties` | chr, list | `yes` if any report says fish kills were reported, `no` if every report that mentions them says none, `not_stated` otherwise; the counties named |
| `respiratory_any`, `respiratory_counties` | chr, list | the same for respiratory irritation |
| `headline_quote`, `headline_report_id` | chr | the key sentence, verbatim, of the report that set `max_category` (ties to the latest report), at most 300 characters |
| `noaa_report_ids`, `noaa_condition_quote`, `noaa_condition_report_id` | list, chr, chr | the NOAA bulletins of the month and the conditions sentence of the latest Southwest or Northwest Florida bulletin |
| `note` | chr | the fixed note of pre-2001 months and of tier D months; `NA` otherwise |

## reports.csv

| column | meaning |
|---|---|
| `report_id` | `fwc_YYYYMMDD` (one FWC report per date: the Friday report, or a midweek update, never both on one day); `noaa_YYYYMMDD_<reg>` with `reg` in `sw`, `nw`, `ec` |
| `source` | the source of the preferred copy: `fwc_web`, `fwc_govdelivery`, `noaa_habofs` |
| `publisher` | `FWC-FWRI` or `NOAA NOS` |
| `report_date`, `title` | the date the report carries; its heading or bulletin title |
| `era` | the format the parser read: `regional` (2001 to about 2013: "Regional Red Tide Summaries" with "East Region:", "Northwest Region:", "Southwest Region:"), `midweek` (a midweek update), `summary` (about 2013-2015: "Red Tide Summary"), `status` (about 2015-2018: "Red Tide Status", the county clause grammar), `current` (2019 onward: "Red Tide Status Update for", the four headings), `habofs` (NOAA) |
| `regions` | list of `ec`, `nw`, `sw` the report covers |
| `regions_none` | the regions whose paragraph says the organism was not found and names no county |
| `period_start`, `period_end`, `period_derived` | the sampling period the report states; `period_derived` is `yes` when it was taken from "over the past week" rather than stated |
| `url` | the report's own address: the status page as it was addressed then (it shows the current week now), the bulletin page (live), the NOAA PDF |
| `archive_url`, `archive_timestamp` | the archived page a reader opens (the Wayback Machine, with its banner) and the capture timestamp; `NA` for a NOAA PDF or a live snapshot |
| `text_path`, `section`, `text_sha256`, `n_chars` | the stored text of the preferred copy (a whole page, under `raw/`, relative to the dataset root), which dated section of it this report is (1 unless the page holds a midweek update beside the Friday report), the copy's digest and length |
| `bloom_statement`, `bloom_reported`, `max_category` | the report's own bloom wording (`yes`, `no`, `not_stated`); `yes` when any county category is medium or high; the highest category named |
| `county_categories` | `County:min-max:n;...`, one entry per county clause in the report's order, e.g. `Pinellas:background-low:9`; a county named only in the bloom sentence of the current format ("Bloom concentrations (>100,000 cells/liter) were observed in N samples from X County") appears once as `medium-medium`, the floor of FWC's bloom criterion (its row in `report_counties.csv` carries the qualifier `bloom_statement`); a county the sentence restates keeps its clause entry alone |
| `counties_detected` | list |
| `fish_kills`, `fish_kill_counties`, `respiratory`, `respiratory_counties` | `yes`, `no`, `not_stated`; the counties named |
| `key_sentence` | verbatim: the sentence that states the bloom, else the first sentence of the Southwest Florida or Current Conditions paragraph |
| `parser`, `parser_version` | the parser function and its version constant |
| `parse_quality` | `full` (date, region, max category and key sentence set), `partial` (date and key sentence), `text_only` |
| `parse_flags` | list of flags: `no_date`, `date_from_capture_bound`, `date_from_map_caption`, `no_region`, `county_unparsed:<clause>`, `number_word_unknown:<w>`, `category_unparsed`, `category_without_county` (a category named with no county to carry it, an offshore patch), `bloom_phrase_as_medium` (a county named only in the bloom sentence, recorded as medium), `period_derived`, `title_sent_mismatch`, `wb_rewritten`, `stale_page`, `text_short`, `noaa_scanned_empty` |
| `n_copies`, `copy_ids`, `copies_disagree` | how many copies were retrieved and which (`<copy key>#<section>`); `yes` when a copy's parse differs from the preferred copy's on the maximum category, the bloom statement or an impact (listed in `checks/dedupe_groups.csv`) |

Categories, ordered: `not_detected` < `background` < `very_low` < `low` < `medium` < `high` (FWC's key: background at or below 1,000 cells/L; very low above 1,000 to 10,000; low above 10,000 to 100,000; medium above 100,000 to 1,000,000; high above 1,000,000).

## report_counties.csv

`report_id, region, county, cat_min, cat_max, n_samples, qualifier, verbatim`: one row per county clause, `qualifier` among `alongshore`, `offshore`, `inshore`, `bloom_statement` (a county named only in the bloom sentence, as medium), `NA`, and the clause verbatim.

A county name counts as the county only when it names the county: "Gulf" in Gulf Coast, Gulf of Mexico or "the Gulf", "Bay" after another capitalized word (Tampa Bay, Sarasota Bay, St. Joseph Bay), "Indian River" in Indian River Lagoon, "Walton" in Fort Walton Beach and "manatee" the animal are not; "County" or "counties" after the name always is. The same reading serves the county clauses, the fish kill and respiratory irritation lists and the second extraction.

## copies.csv

`copy_id, report_id, source, url, archive_url, archive_timestamp, text_path, section, sha256_text, n_chars, preferred, agrees_with_preferred, copy_flags`: every retrieved copy of every report (`copy_id` is `<copy key>#<section>`); `preferred` is `yes` for the copy whose parse the report row uses: the copy with the most county clauses, then the most impacts stated, then the longest key sentence, ties to the latest capture; `agrees_with_preferred` is `yes` when the copy's parse gives the same maximum category, bloom statement, fish kills and respiratory irritation as the preferred copy's. The stored copies sit under `raw/<source>/<yyyy>/`: a page capture as `<capture date>_wb<capture timestamp>.txt`, a live snapshot as `<report date>_live<stamp>.txt`, a bulletin as `<report date>_gd<id>.txt`, a NOAA bulletin under its own file name; each with a JSON sidecar (source, url, archive_url, fetch_url, timestamps, digests, charset, extractor, the dated headings found, flags).

## sources.csv, third_party_links.csv

`sources.csv`: `id, label, short, kind, home_url, note`. `third_party_links.csv`: `report_date, yrmo, host, url, note` (reproductions on START, Fly Life, SFWMD and the like, found while searching; nothing stored from them).

## The compilation rule (months from reports)

1. A report belongs to the month of its `report_date`, never of its sampling period.
2. `period_start` and `period_end` are the minimum and maximum over the month's FWC reports, stated periods first, derived ones flagged.
3. `max_category` is the ordinal maximum over the month's FWC reports, with the report that set it; `bloom_reported` follows from it.
4. County lists are unions over the reports; yes/no fields follow the rule stated in the table above.
5. The headline is the key sentence of the report that set `max_category`, ties to the latest report.
6. The NOAA columns take the latest Southwest or Northwest Florida bulletin of the month.
7. Months before 2001 get the tier `pre2001` and the note "No FWC status report existed before 2001; the FWC samples are the record for this month." Months from 2001 with nothing retrieved get tier `D` and the note "No FWC status report was retrieved for this month."

## Changelog

- 1.0 (draft, 6 Nov 2026): first definition.
- 18 Nov 2026 (parser version 3, dataset 0.9.1), after the reviewer's audit: the bloom sentence of the current format no longer repeats a county that has a clause row (487 restated rows in 125 reports, every one `medium-medium` beside the clause's range), and a county named only there carries the qualifier `bloom_statement`; the place names that carry a county's name (Gulf Coast, Tampa Bay, the Indian River Lagoon, Fort Walton Beach, the manatee) are no longer read as the county, in the clauses and in the impact lists alike.
- 7 Nov 2026 (parser version 2): the formats of 2001 to 2003 ("RED TIDE STATUS AS OF" headings, region paragraphs with "status-" or "region:", an undated page dated by its capture with the flag `date_from_capture_bound`), the 2020-2021 page dated by its map caption (flag `date_from_map_caption`), sample counts in parentheses after the county (2021), sections of headings and links only yield no report; `reports.csv` gains `regions_none` and `copies_disagree`, `copies.csv` carries `agrees_with_preferred` instead of a digest comparison.
