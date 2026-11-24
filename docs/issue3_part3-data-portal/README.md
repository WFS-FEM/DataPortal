# Issue #3: the red tide data portal (Part 3 of the portal)

The data behind the maps as downloads, for a range of months and for the whole grid or a region: a monthly table, the cell values, the FWC samples, and the maps as ESRI ASCII grids and as one NetCDF file, from a Data page in the app and from `scripts/export.R`. Every download is one zip with a README and is checked against its region before it is delivered. Part 3 of the portal (RedTideMaps [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23)), after the viewer (#1) and the figure exports (#2, #15). Issue [#3](https://github.com/WFS-FEM/DataPortal/issues/3), branch `3-build-red-tide-data-export-portal`, pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18), November 2026. The plan, with Holden's decisions (P1 to P4) and the routine calls (P5 to P19), is `issue3-part3-data-portal-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), the baseline, this folder with the plan, the draft pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18); two leftovers of the session of #11 (the dataset's test count in the root README, the ending of #11 in its folder) | the folder; the pull request | e380152 (docs), docs |
| 1 | the tables for the whole domain, without a page: the region, the monthly table, the cell values, the samples, the grid table, the README of a download and its check before delivery; `scripts/export.R <product> data` | A (with Holden, 24 Nov 2026): the whole record and the year 2018 from the command line; the 37 columns and the README's text for Holden's wording; times and sizes; the whole-domain table equal to the bundle's summary; the cache untouched | cdf9b22 (feat), a7cef9a (test), docs |
| 2 | the grids for the whole domain: ESRI ASCII per month, one NetCDF file; ncdf4 among the Suggests | B: the grid of 2018-09 and the NetCDF file of 2018 read back; times and sizes; Holden opens the NetCDF file in his own tools and one ASCII grid in a GIS | |
| 3 | the Data page for the whole domain: the choices, the map, "All months available", the summary, the download | C: the page in headless Chrome; then Holden's click-through and real downloads | |
| 4 | the bounding box by coordinates: the box and its refusals, the cropped grids, the overlay on the map, the series of the region, the checks that the data lie within the box | D: the checks on the fixture and on the real grid; a figure drawn from a download itself; Holden types boxes and downloads | |
| 5 | drawing the box on the map | E: the synthetic-drag log; then Holden's mouse and touch | |
| 6 | a free region: prototypes of the lasso and the brush, Holden's choice, then the tool | F: the prototypes, then a download of a drawn region; Holden draws | |
| 7 | the root README, this folder's results, the checklist; the pull request ready | G: Holden's review; who merges and deletes the branch | |

## Files

| File | What |
|---|---|
| `issue3-part3-data-portal-plan.md` | the plan as approved on 24 Nov 2026 |
| `checklist.md` | the verification of the plan's section 6, filled in as the steps complete |
| `figures/` | the samples and figures approved at the checkpoints; `figures/redtide_data_201801-201812/` holds the README and the monthly table of the download of 2018 |
| `coastal_samples_issue3.R` | where the bundle's samples fall on the grid: the numbers of the section on the coastal stations (`Rscript docs/issue3_part3-data-portal/coastal_samples_issue3.R` from the repository root) |
| `hoard/` | local copies: the handoff note of the session of #11, the downloads of the checkpoints (gitignored) |

## Results

The sections are in the order of the work.

### Step 0: the baseline and the decisions (24 Nov 2026)

**The baseline.** In the renamed folder, `C:\Repos\WFS-FEM\DataPortal`, on `main` at `485db0a`, the commit the branch starts from: `testthat::test_dir("tests/testthat")`, 1,046 assertions, 0 failed, 0 skipped, in 21 s (490 in `test-export.R`); the dataset's suite from `datasets/redtide_reports/`, 337 assertions, 0 failed, in 4 s. The runs changed no file: `git status` showed Holden's two files only, and the newest files of `cache/` and `data/` predate the runs.

**Holden's decisions (24 Nov 2026).** A "Data" page in the navbar (P1). The monthly table carries the exposure and all four groups of metrics: the bloom extent, the mean and the maximum, the FWC samples in the region, the flags of how the map was made (P2). One row per month, no yearly or seasonal table (P3). The single-file grid format is NetCDF through ncdf4, optional, in place of the GeoTIFF the issue names (P4; he chose it on reading the first draft of the plan). The routine calls P5 to P19 are in the plan, section 3.

### Step 1: the tables for the whole domain (24 Nov 2026)

**The code.** `R/region.R`: the region as given and as resolved to cells (the whole domain so far), its window and its samples. `R/data_tables.R`: the monthly table, the table of the cells, the samples, the cell values written month by month, the CSV dialect, the definitions of the columns and the short description of each table. `R/export_data.R`: the request (`export_spec_data()`), the writer (`export_run_data()`), the check before delivery (`export_verify_data()`) and the README. `scripts/export.R` has the kind `data`, and the two presets `max_rows`. No function that existed was changed.

**A download** is one zip. The whole domain in 2018 (its README and its monthly table are under `figures/redtide_data_201801-201812/`):

| file | rows | holds |
|---|---|---|
| `redtide_monthly_201801-201812.csv` | 12 | one row per month, 37 columns |
| `redtide_values_201801-201812.csv` | 45,384 | `year_month, year, month, cell, lon, lat, value`: the 3,782 data cells in each of the 12 months, zeros included |
| `redtide_samples_201801-201812.csv` | 9,025 | `year_month, year, month, cells, lon, lat, cell, cell_type`: the bundle's rows, with the type of each sample's cell in words (6,434 `water`, 2,588 `coastal`, 3 `outside`) |
| `redtide_grid.csv` | 3,782 | `cell, row, col, lon, lat, km2, depth_m, nearshore`: the region as resolved |
| `README.txt` | | the region as given and as resolved, the months, the files with a short description of each, a definition of every column, the checks, what to know before using the data, the provenance, the attribution |

**The description of each file**, as the README prints it under the file's name and rows (`data_descriptions()`; asked for by Holden at checkpoint A). Each one gives the table's name, what it is, and what a row carries; the wording follows what the product carries (the classes, the samples and their source, the columns on how a map was made, the optional columns of `grid.csv`).

| file | its description |
|---|---|
| `redtide_monthly_201801-201812.csv` | The monthly table: the time series of the region. Each month's exposure (the sum of the cell values), mean and maximum; the cells above zero by class, and the cells and their area at or above each threshold; the samples taken there; how the map was made. |
| `redtide_values_201801-201812.csv` | The cell values: the maps as a table. The value of each grid cell of the region in each month, in cells/L, with the cell's number and the longitude and latitude of its center. |
| `redtide_samples_201801-201812.csv` | The samples: observations, not map values. Each sample taken in the region in these months (FWC FWRI red tide samples), with its count in cells/L, its own longitude and latitude, and the grid cell it falls in with that cell's type (water, coastal or outside). |
| `redtide_grid.csv` | The grid cells: the region as resolved. Each grid cell of the region that carries data: its number, row and column, the longitude and latitude of its center, its area, its depth and the nearshore flag. The other tables name a cell by this number. |

With the values above zero only, the second reads: "The cell values: the maps as a table, the values above zero only. Each value, in cells/L, with the cell's number and the longitude and latitude of its center; a cell of the region that a month does not list is at zero in that month."

**The 37 columns of the monthly table**, in order: `year_month, year, month`; `n_cells, km2_cells`; `exposure, mean, max_cells, max_cell, max_lon, max_lat`; `n_pos, n_le1k, n_1k_10k, n_10k_100k, n_100k_1M, n_gt1M`; `n_ge10k, km2_ge10k, n_ge100k, km2_ge100k, n_ge1M, km2_ge1M`; `n_samples, n_samples_water, n_samples_pos, s_le1k, s_1k_10k, s_10k_100k, s_100k_1M, s_gt1M, s_max`; `use, fit_status, converged, viirs_status, hull_flagged`. The names of the classes and of the total come from the bundle (`style.json`, `layers.csv`), so another product on the schema gets its own.

**From the command line** (`Rscript scripts/export.R redtide data ...`; the time is the script's own, after the product is built; the files are under `hoard/checkpoint_A/`):

| arguments | the download | time | size |
|---|---|---|---|
| `201801 201812 --items monthly,values,samples` | 12, 45,384, 9,025 and 3,782 rows | 0.8 s | 340 KB |
| `all` | the monthly table of the whole record, 502 rows, and the grid cells | 0.5 s | 86 KB |
| `all --items monthly,values,samples` | 502, 1,898,564, 181,411 and 3,782 rows; 113.1 MB before the zip | 14.9 s | 9,136 KB |
| `all --items values --no-zeros` | the 51,872 values above zero and the grid cells | 0.8 s | 546 KB |
| `201809 --items monthly,values` | 1 row, 3,782 rows and the grid cells | 0.4 s | 79 KB |

Refused with the reason: `--items maps` ("Unknown table: maps (available: monthly, values, samples)"), `--region moon` ("Unknown region: moon (available: domain)"), the placeholder month `202611` ("No map for the first month (202611): the record runs from Jan 1985 to Oct 2026"), and a table over the row limit ("The cell values would hold 40 rows (20 cells x 2 months); a download holds at most 30: ask for fewer months, a smaller region, or the values above zero only", on the fixture with a limit of 30).

**The check before delivery.** The files are written into a temporary folder, read back from disk and tested, and zipped only when every test passes; the README prints the sentences of the check.

| file | tested |
|---|---|
| the grid table | its cells are the region's, each a data cell; each center is its cell's, lies in that cell (`cell_at()`) and in the region |
| the cell values | the number of rows; every month in the request and the three date columns in agreement; every cell in the region; each center its cell's; no cell twice in a month; every value the product's; with zeros every month holds every cell, without them no value is zero |
| the monthly table | its months; the total and the cells above zero recomputed month by month from the product; the cell values written sum to it; for the whole domain its 26 shared columns equal the bundle's summary |
| the samples | the number of rows; every row the bundle's; every sample in the region by its own coordinates |

The tests alter one line of one file at a time, 18 faults in all (a row dropped, a month outside the request, a land cell, a cell of water without data, a shifted center, a repeated cell, a changed value, a changed total, a changed code of `use`, a changed sample, a changed type of a sample's cell, a zero among the values above zero, and others): the check refuses each with its message, as in "mini_values_202401-202402.csv: a cell outside the region". A failed check, a refused request and a missing `ATTRIBUTION.md` deliver nothing and leave no temporary folder.

**The coastal stations (Holden's question at checkpoint A, 24 Nov 2026).** In the samples of 2018 he saw that many rows had the bundle's `water` at `FALSE`, which the README called "a cell the grid calls land", and asked whether the model still uses them and whether "nearshore" would name them better. The numbers are those of `coastal_samples_issue3.R` in this folder.

| where the sample falls | samples | with a count above zero |
|---|---|---|
| a water cell with map values | 137,082 | 30,701 |
| a cell the grid treats as land | 44,236 | 8,352 |
| just outside the grid | 93 | 6 |

- **The model uses them.** Read in the pipeline's code (RedTideMaps at `d314efe`): `fn.filter_hab_data()` (`scripts/get_HAB_data.R`) drops the samples of the Atlantic-side box and crops to the grid's box, and its land polygons are "for the basemap only (no longer used to exclude points)"; `fn.fit_monthly_sdmTMB()` (`scripts/sdmTMB_HAB_data.R`) fits to the samples at their own longitude and latitude, on a mesh built from the sample positions. The delivered maps come from the lognormal model on the positive samples, in the months with more than five of them, and `fn.buffered_hulls()` builds the hulls from the same positive samples. The land of the grid enters after the fit, when the prediction is put on the cells: a sample in a bay shapes the water cells around it, and its own cell has no map value.
- **What they are.** 24.4% of the samples (4.0% to 31.9% by year). 99.3% of them (43,938) lie in a cell that touches a water cell of the grid, at a median of 6.2 km from the center of the nearest water cell (96.5% within 10 km): stations at the shoreline, in the bays and in the estuaries, in cells the template gives no depth.
- **Why not "nearshore".** The pipeline's nearshore set is 189 water cells (`grid.csv$nearshore`, a column of the grid table of every download), and 105,985 samples lie on them, 31,097 on the other water cells. The word would name two groups, one with map values and one without.
- **Holden's choice: "coastal", in words.** The samples table carries `cell_type` in place of the bundle's logical `water`: `water` (a water cell of the grid, with map values), `coastal` (a cell the grid treats as land) and `outside` (just off the grid); a fourth value, `no_data`, names a water cell without map values, where the pipeline keeps no sample today. The README says "coastal stations (cells the grid treats as land)", defines the column, and says that a coastal station has no map value in its own cell. `n_samples_water` of the monthly table keeps the bundle's name and counts the samples of type `water`.

**Checks.** The suite: 1,549 assertions, 0 failed, 0 skipped (1,046 before this issue; 45 in `test-region.R`, 191 in `test-data-tables.R`, 267 in `test-export-data.R`; 490 in `test-export.R`, not edited); the dataset's suite, 337, 0 failed. For the whole domain the monthly table is identical to the bundle's summary in the 26 columns they share: on the fixture, whose summary the fixture maker computes separately, and on the real product over the 502 months. The row of September 2018 reads `exposure` 310492554.24511719, `n_pos` 648, `km2_ge10k` 49160.491033157472 and `max_cell` 2864, the bundle's values. The cache: `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and under `3d4bbc34` (1,507 files). A figure export is as before: `scripts/export.R redtide map 201809`, 0.3 s, 135 KB.

**Changes to the plan.**
- The check compares the numbers it reads back with the product's within a relative tolerance of 1e-12 (1e-9 for sums), not by identity, so that it stays sound on a host whose reading of 17 digits differs in the last place. On this machine they read back to the same doubles, and the tests assert identity.
- `region_holds()` is the region's rule on a point; the check and the selection of the samples both ask it.
- `tests/testthat/helper-source.R` gained `tmp_folder()` and `real_product()` (the real product, built once). The in-memory variants of the fixture join with the box, at step 4.
- The items are `monthly`, `values` and `samples`; `ascii` and `netcdf` join at step 2.
- The README lists each file with a short description, added at checkpoint A at Holden's word (`data_descriptions()` in `R/data_tables.R`); the grids of step 2 get theirs there.
- P6 has one exception: in the samples table the bundle's logical column `water` is given in words as `cell_type` (`sample_cell_type()`), Holden's choice at checkpoint A.

**Checkpoint A (Holden, 24 Nov 2026).** Put to him: the wording of the README, above all "Before you use the data" and the definitions of the columns (`figures/redtide_data_201801-201812/README.txt`); the 37 columns and their names; the name of the zip, which is the same for any choice of tables (`redtide_data_201801-201812.zip`), so that a second download of the same months replaces the first in a folder and a browser adds "(1)". His answers: the README looks good overall, with a short descriptor wanted for each of the four files; the column names look good; the name of the zip is appropriate. The descriptors were added the same day and sent to him to examine. On reading the samples he asked about the rows in cells the grid treats as land, and chose "coastal" in words (the section on the coastal stations above); the download was remade and sent to him again, and he gave the word to commit step 1 with these notes.
