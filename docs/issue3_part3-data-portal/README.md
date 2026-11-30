# Issue #3: the red tide data portal (Part 3 of the portal)

The data behind the maps as downloads, for a range of months and for the whole grid or a region (a bounding box, typed or drawn on the map, or a free region made with a lasso or a brush): a monthly table, the cell values, the FWC samples, and the maps as ESRI ASCII grids and as one NetCDF file, from the Data Export page of the app and from `scripts/export.R`. Every download is one zip with a README and is checked against its region before it is delivered. Part 3 of the portal (RedTideMaps [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23)), after the viewer (#1) and the figure exports (#2, #15). Issue [#3](https://github.com/WFS-FEM/DataPortal/issues/3), branch `3-build-red-tide-data-export-portal`, pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18), November 2026. The plan, with Holden's decisions (P1 to P4) and the routine calls (P5 to P19), is `issue3-part3-data-portal-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), the baseline, this folder with the plan, the draft pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18); two leftovers of the session of #11 (the dataset's test count in the root README, the ending of #11 in its folder) | the folder; the pull request | e380152 (docs), docs |
| 1 | the tables for the whole domain, without a page: the region, the monthly table, the cell values, the samples, the grid table, the README of a download and its check before delivery; `scripts/export.R <product> data` | A (with Holden, 24 Nov 2026): the whole record and the year 2018 from the command line; the 37 columns and the README's text for Holden's wording; times and sizes; the whole-domain table equal to the bundle's summary; the cache untouched | cdf9b22 (feat), a7cef9a (test), 42399df (docs) |
| 2 | the grids for the whole domain: ESRI ASCII per month, one NetCDF file; ncdf4 among the Suggests | B (with Holden, 24 Nov 2026): the grid of 2018-09 and the NetCDF file of 2018 read back, in base R, through ncdf4 and through terra; a figure drawn from the two files; times and sizes; Holden opens the NetCDF file in his own tools and one ASCII grid in a GIS | 30c2487 (feat), 8b42b08 (build), 167f743 (test), dd21ff7 (docs) |
| 3 | the Data page for the whole domain: the choices, the map, "All months available", the summary, the download | C (with Holden, 24 Nov 2026): the page in headless Chrome; then Holden's click-through and real downloads | a80087e (feat), d3e01f2 (test), 8bdb488 (docs); his changes at the checkpoint: bd172f6 (feat), 93109e3 (test) |
| 4 | the bounding box by coordinates: the box and its refusals, the cropped grids, the overlay on the map, the series of the region, the checks that the data lie within the box | D (with Holden, 25 Nov 2026): the checks on the fixture and on the real grid; a figure drawn from a download itself; the page in headless Chrome; Holden typed boxes and downloaded them | 0baa002 (feat), f64dd79 (build), 311f3c0 (test), b8d51d7 (fix), a58c69d (test), 42c0b03 (docs); the graticule and the readout: 5bea6af (feat) |
| 5 | drawing the box on the map | E (with Holden, 25 Nov 2026): the log of the drags sent to the page, a mouse and a finger; Holden's mouse and touch screen; the data of a box checked against the bundle and the pipeline's own files | 0f607eb (feat), 941995f (test), 055872e (docs) |
| 6 | a free region: a set of grid cells made on the map with a lasso or a brush, or given as a file on the command line; the region file in the zip | F (with Holden, 25 Nov 2026): both tools on the page, the log of the strokes sent to it, a mouse and a finger, and a download of a drawn region; Holden tried both tools and kept both | 115e17d (feat), 9f212d2 (test), dfe4c2d (fix), a38aa98 (test), 11db3ff (docs) |
| 7 | the root README, this folder's results, the checklist; the plan's verification read against the tests; the last checks at the final code; the pull request ready | G (with Holden, 25 Nov 2026): his review of the pull request; merged with a merge commit and the branch deleted, at his word | 33b5874 (test), 68caf07 (docs); the merge: 0c7e2b5 |

## Files

| File | What |
|---|---|
| `issue3-part3-data-portal-plan.md` | the plan as approved on 24 Nov 2026 |
| `checklist.md` | the verification of the plan's section 6, filled in as the steps complete |
| `figures/` | the samples and figures approved at the checkpoints; `figures/redtide_data_201801-201812/` holds the README and the monthly table of the download of 2018 |
| `coastal_samples_issue3.R` | where the bundle's samples fall on the grid: the numbers of the section on the coastal stations (`Rscript docs/issue3_part3-data-portal/coastal_samples_issue3.R` from the repository root) |
| `grids_figure_issue3.R` | the grids of a download read back and drawn: it makes the download of 2018 with both grid formats, prints what the files say of themselves and writes `figures/grids_201809.png` (run the same way) |
| `box_figure_issue3.R` | the data of a bounding box drawn from a download itself: it makes the download of the test box for 2018 with every item, prints what its files hold and writes `figures/box_83.5W-82W_26.5N-28N.png` (run the same way) |
| `data_accuracy_issue3.R` | are the data of a download accurate: it makes downloads from the command line and checks their files, without the portal's code, against the bundle read in base R and against the pipeline's own ASCII maps and sample table in the RedTideMaps clone beside this repository, a box and a free region made of the box's cells (run the same way; `--tamper` shows that it notices a changed value) |
| `hoard/` | local copies (gitignored): the handoff note of the session of #11, the downloads of the checkpoints, and under `hoard/browser_check/` the driver pages, the runners and the logs of the checks in headless Chrome |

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

### Step 2: the grids for the whole domain (24 Nov 2026)

**The code.** `R/data_grids.R`: the values of a month on a region's window, the writer and the reader of an ESRI ASCII grid in base R with its projection file, the writer and the reader of the NetCDF file through ncdf4, and the check of each format on a file as written (`check_ascii_grid()`, `check_netcdf_grid()`). `R/export_data.R`: the items `ascii` and `netcdf` in the request (`spec$grids`), in the writer, in the check before delivery and in the README, and the global attributes of the NetCDF file. `R/data_tables.R`: the description of the two formats. `R/product.R`: the product carries `layer_name`, the layer's name in `layers.csv`. `R/packages.R`, `scripts/check_packages.R` and `DESCRIPTION`: ncdf4 among the Suggests, looked up without loading it. `scripts/export.R`: `--items` takes `ascii` and `netcdf`.

**The ESRI ASCII grids.** One file per month in the folder `ascii/` of the zip, `redtide_values_<yyyymm>.asc`, each with a `.prj` that names WGS 84. The header of September 2018, with the keys of the pipeline's files:

```
NCOLS 78
NROWS 66
XLLCORNER -87.5
YLLCORNER 25
CELLSIZE 0.083333333333333329
NODATA_value -3.4e+38
```

The values follow row by row from north to south, one space between them, LF line ends. The numbers follow the bundle's rule (15 significant digits, 17 where 15 do not read back), so a reader that parses the text as doubles gets the product's values; the cell size is the grid's own, 1/12 degree printed in full, not the 15-digit string of the pipeline's header. NODATA stands on land, on the water without data (the Atlantic-side box) and, for a region smaller than its window, on the window's other cells. The grids are cropped to the region's window; for the whole domain that is the whole grid. A product whose cells are not square is refused ("ESRI ASCII grids need square cells: the cells of Mini are 0.166667 by 0.1 degrees", the fixture). GIS software reads such a grid as 32-bit floats: of the 51,872 values above zero of the record, 85.8% are 32-bit floats exactly and the others differ from the nearest one by 5e-15 at most, relative (measured during the build).

**The NetCDF file.** One file, `redtide_values_201801-201812.nc`: NetCDF-4, compressed (deflate level 4, one chunk per month), CF-1.8.

| in the file | what |
|---|---|
| `redtide(time, lat, lon)` | the maps in cells/L as doubles; `_FillValue` NaN on land, on the water without data and outside the region; `long_name` "Karenia brevis cell concentration, delivered map" (the layer's name in `layers.csv`); `grid_mapping` `crs`; `cell_measures` "area: km2" |
| `lon`, `lat` | the bundle's cell centers, taken from `grid.csv` (centers recomputed from the extent differ in the last digit); latitude from south to north |
| `time`, `yrmo(time)` | the first day of each month in days since 1970-01-01 (calendar standard); the month as YYYYMM |
| `cell(lat, lon)`, `km2(lat, lon)` | the number of the grid cell, as in the tables, and its area |
| `crs` | WGS 84 longitude and latitude: `grid_mapping_name`, the ellipsoid, the well-known text |
| global attributes | `Conventions`, `title`, `creator_name`, `source` (the data line), `acknowledgement` (the funding), `bundle`, `region` (as given and as resolved), `comment` (what to know before using the maps) |

The file carries no date of writing, so the same request writes the same file (the same md5, tested). Shuffling the bytes before the compression made the file larger and was left out: for the whole record 464.5 KB without it and 622.8 KB with it, against 20.2 MB uncompressed (measured during the build on the main variable alone).

**From the command line** (`Rscript scripts/export.R redtide data ...`; the files are under `hoard/checkpoint_B/`):

| arguments | the download | time | size |
|---|---|---|---|
| `201809 --items ascii` | one grid with its `.prj`, and the grid cells | 0.3 s | 62 KB |
| `201801 201812 --items netcdf` | the NetCDF file of 12 months, and the grid cells | 0.4 s | 89 KB |
| `201801 201812 --items ascii,netcdf` | 12 grids, the NetCDF file, and the grid cells | 0.6 s | 120 KB |
| `201801 201812 --items monthly,values,samples,ascii,netcdf` | everything for 2018: 30 files | 1.1 s | 403 KB |
| `all --items ascii` | 502 grids with their `.prj`, 11.1 MB before the zip | 6.7 s | 706 KB |
| `all --items netcdf` | the NetCDF file of the 502 months | 0.7 s | 424 KB |
| `all --items monthly,values,samples,ascii,netcdf` | everything for the whole record: 1,010 files, 124.3 MB before the zip | 22.1 s | 10,152 KB |

The table of the grid cells is in every download (54 KB of each zip for the whole domain). Refused with the reason: an unknown item ("Unknown item: maps (available: monthly, values, samples, ascii, netcdf)"; the word was "table" at step 1), the NetCDF file where ncdf4 is not installed ("The NetCDF file needs the ncdf4 package, which is not installed here: install.packages(\"ncdf4\")"; the other items are made without it), and the ASCII grids of a product whose cells are not square.

**The README of a download with grids** lists them under Files with their descriptions, lays them out in a section Grids (the header and the order of the ASCII grids; the variables of the NetCDF file), prints two more sentences of the check and two more of "Before you use the data": land and the water without data are missing in the grids, and the grids are files for a GIS and for analysis on the region's window, not Ecospace driver files, which remain the pipeline's own on the full grid.

**The check before delivery.**

| file | tested |
|---|---|
| each ESRI ASCII grid | read back in base R; the centers of its cells, rebuilt from the header as written, each fall in the cell of the region's window they stand for (`cell_at()`) and equal the bundle's centers within 1e-9 degrees; the cells with a value are the region's data cells and no other; every value is the product's; its projection file is the one of WGS 84 |
| the NetCDF file | read back through ncdf4; its dimensions are the request's; its cell numbers are the window's; each coordinate is the bundle's center of its cell and falls in that cell; its months and dates are the request's; its areas are the cells'; in every month the cells with a value are the region's data cells and no other, each with the product's value |

The tests alter the files by hand, one fault at a time: 12 faults in an ASCII grid (the corner moved by a cell to the east and to the north, another cell size, a corner shifted within the cells, a size that disagrees with the values, a value on land, a value on water without data, a data cell at NODATA, a changed value, the grid of another month, a value on the other cell of a cropped window, no file) and 13 in the NetCDF file (a changed value, a value on land and on water without data, a missing value on a data cell, a changed month, a changed date, a changed cell number, a moved longitude, a changed area, another request, another region, a file that is not NetCDF, no file), each refused with its reason; and 7 in a download, each named with its file, as in "ascii/mini_values_202402.asc: its header does not place the cells on the region's window".

**Read back** (`grids_figure_issue3.R`, which makes the download of 2018 with both formats and reads its files). The ASCII grid of September 2018: 3,782 cells with a value of 5,148, 648 above zero, their sum 310492554.24511719, the bundle's exposure of the month. The NetCDF file (60 KB): 78 longitudes from -87.458333333333329 to -81.041666666666671, 66 latitudes from 25.041666666666668 to 30.458333333333332, 12 time steps from 2018-01-01 to 2018-12-01; in September the same 3,782 cells and the same sum. The two readings hold the same numbers, the product's, and their centers agree within 3.6e-15 degrees. Through terra 1.8.80 with GDAL 3.11.4: the ASCII grid with the extent -87.5 to -81 and 25 to 30.5, the cell size 0.083333333333333329, WGS 84 from the `.prj`, 32-bit floats, the same cells with a value and no difference to the product in that month; the NetCDF file with the same extent, EPSG 4326, 12 layers dated 2018-01-01 to 2018-12-01, doubles, the product's values. `figures/grids_201809.png` draws the two readings side by side from the files alone: the same map, north up.

![The ESRI ASCII grid and the NetCDF file of September 2018, each drawn from the download's own file](figures/grids_201809.png)

**Checks.** The suite: 1,816 assertions, 0 failed, 0 skipped (159 in `test-data-grids.R`, 8 in `test-packages.R`; 364 in `test-export-data.R`, 193 in `test-data-tables.R`, 42 in `test-product.R`; 490 in `test-export.R`, not edited); the dataset's suite, 337, 0 failed. ncdf4 is looked up without loading it (`test-packages.R`, in fresh sessions): the package check finds it and leaves it unloaded; a download of the tables and the ASCII grids leaves it unloaded, and so does a request for the NetCDF file; the writing of the NetCDF file loads it. The cache: `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and under `3d4bbc34` (1,507 files).

**Changes to the plan.**
- The numbers of an ASCII grid follow `fmt_num()` (15 significant digits, 17 where needed), not 15 digits always, and the cell size is printed in full: the text then reads back to the product's doubles and to the grid's own cell size.
- The NetCDF file names its cell area as the measure of the cells (`cell_measures`), carries `creator_name`, `source`, `acknowledgement`, `bundle`, `region` and `comment` as global attributes and no date of writing; the long name of its variable is the layer's name of `layers.csv`, which the product now carries (`layer_name`).
- A request says "Unknown item", not "Unknown table", and its line counts the files by kind ("4 CSV files, 12 ESRI ASCII grids and 1 NetCDF file in one zip: ...").
- `check_packages()` has a third list, `asked`, for packages it looks up without loading; ncdf4 is the first.
- `shiny (>= 1.11.0)` of P16 joins `DESCRIPTION` at step 4, with the coordinate inputs that need it.

**For Holden at checkpoint B.** The NetCDF file in his own tools and one ASCII grid in a GIS (the files are in `hoard/checkpoint_B/open_these/`, and were sent to him). To look at in the NetCDF file: the missing value (NaN as the `_FillValue`), the latitude from south to north, the time as the first day of the month with `yrmo` beside it, the name of the variable (`redtide`) and the wording of the attributes. Open with #10: whether the public host carries ncdf4. His word of 24 Nov 2026, with checkpoint C: "I made multiple downloads and they work", and to commit the work; he asked for no change to the NetCDF file.

### Step 3: the Data page for the whole domain (24 Nov 2026)

**The code.** `R/mod_data.R`: the page (`mod_data_ui()`), the request its inputs describe (`data_request()`), the server (`mod_data_server()`: the summary line, the download under a progress bar, the map, the series of the region) and the opening state from `WFS_PORTAL_OPEN`. `R/month_range.R`: the From and To selects of a range of months, lifted out of the Export dialog, which now calls them; its HTML is the same, character for character, in its four states (17,259 characters each, compared with the committed dialog). `www/range.js`: the button "All months available". `R/app_ui.R`: the page "Data" in the navbar between Maps and About (a menu "Data" of the products when there are several) and the script; `R/app_server.R` and `R/mod_product.R`: the module beside the Export dialog's, told which page the navbar shows. `www/portal.css`: the page's rules.

**The page.** On the left: What, as checkboxes (the monthly table, ticked when the page opens; the cell values, with a box under it for the values above zero only; the samples, named as the product's credit names them; the maps as ESRI ASCII grids; the maps as one NetCDF file; a product is offered what it can give, so no samples without samples, no ASCII grids for cells that are not square, no NetCDF file where ncdf4 is not installed); Months, From and To, opening on the year of the last month, and the button "All months available (Jan 1985 to Oct 2026)"; Region, "The whole domain: every grid cell with data." until step 4; one line that says what the download will hold, with the sizes under it, or why it cannot be made; the Download button, shown while the request can be made. On the right: the map of the month the sidebar shows, in the palette shown, with its hover, and under it the series of the region's exposure over the months chosen.

**How it works.** The request is `export_spec_data()` of the page's inputs, a pure reactive; the download is `export_run_data()` inside the download itself, under a progress bar, as in the Export dialog. Everything the user sets is an input set in the browser: the module holds no `update*Input` (tested), and "All months available" sets the four selects in the browser, which report as any pick does. The map is the image module of the Maps page under the id `base`; it follows the month only while the Data page shows, so the Maps page sends what it sent before and one message more at the start of a session (the grid of the second map's hover). The map's wrapper takes the shape of the main panel from the style, so the image fills it edge to edge (632 by 563 px in a window of 1500 by 1100, the image's own ratio of 1.1215), which the overlay of step 4 relies on. In a window narrower than 1300 px the map and the series go under the form. The series is drawn when the request changes, not per month. `WFS_PORTAL_OPEN=data` opens the app on the page.

**In headless Chrome** (Chrome 157, the driver page of `hoard/browser_check/`, a window of 1500 by 1100; no console message and no script error in the run):

| step | seen |
|---|---|
| the app opens | the navbar reads Maps, Data, About; the Data page's map is empty while the Maps page shows |
| Data clicked | the five choices with the monthly table ticked; the months January to October 2026; the summary "2 CSV files in one zip: the monthly table and the grid cells of Jan 2026 to Oct 2026, 3,782 grid cells in the whole domain"; the Download button shown with its link; the map of October 2026 filling its wrapper; the series drawn |
| "All months available" | From and To read January 1985 and October 2026, and the summary follows |
| the cell values ticked | "The cell values hold 1,898,564 rows (3,782 cells x 502 months), more than a spreadsheet opens (1,048,576)."; the box for the values above zero appears, and ticked it gives "51,872 rows (the values above zero)" |
| everything ticked | "4 CSV files, 502 ESRI ASCII grids and 1 NetCDF file in one zip: ..." with the sizes of the tables and of the grids |
| nothing ticked | "Nothing to export: choose a table or a grid", in the refusal's colors; the Download button hidden |
| a reversed range | "The last month (Jan 2018) is before the first (Dec 2018)"; the button hidden |
| 2018, the monthly table and the NetCDF file | the link fetched inside the page: status 200, `redtide_data_201801-201812.zip`, `application/zip`, 93,739 bytes, first bytes "PK" |
| 2018, everything | fetched: 412,893 bytes, the size of the same download from the command line (step 2) |
| the left arrow on the Data page | the month steps back and the page's map follows; on the Maps page two more steps leave the Data page's map as it was; back on the Data page it shows the month of the control, and the request is kept |

After the page had settled no output was marked as recalculating and the summary line stood at full opacity; the page switches off Shiny's fade of an output that is being recalculated, as the Maps page does. The screenshots at three window sizes are under `figures/` (`data_page_1500x1100.png`, `data_page_1100x800.png`, `data_page_1900x1200.png`).

![The Data page in a window of 1500 by 1100 px](figures/data_page_1500x1100.png)

**Checks.** The suite: 1,917 assertions, 0 failed, 0 skipped (101 in `test-data-page.R`, new; 131 in `test-modules.R`, where one test now finds the month control by its class, since the ids of the page's month selects end in "month-label"; 490 in `test-export.R`, not edited). The download of the page holds the files the command line writes for the same request: the same names, sizes and checksums inside the zip (`test-data-page.R`, on the fixture), and for 2018 with everything the same 412,893 bytes fetched in the browser as written by `scripts/export.R`. The cache: 0 months rendered and 502 up to date under each key.

**Checkpoint C (Holden, 24 Nov 2026).** He made several downloads in his browser and they work, and gave the word to commit. His changes, which follow these commits: the tab named "Data Export"; the README's text on the page under the current content, with four tables of the columns and their descriptions; the sidebar kept, its button renamed "Export Maps"; the tab "Maps" renamed "Dashboard".

**His changes, made the same day** (bd172f6, 93109e3). The tabs read "Dashboard" (the maps) and "Data Export" (the page of this issue), and the menu of several products is titled "Data Export" as well. The sidebar's button reads "Export Maps". The palette toggle stands in the month control, under its buttons and above the play speed, a further change he asked for that evening (`mod_month_ui(above_speed = )`). The page's title reads "Data Export: Red Tide Maps", and under the form and the map stands "About the files" (`data_readme_ui()`): what each file is, a table of column and description for each of the four tables (the monthly table with its 37 columns, the cell values with 7, the samples with 8, the grid cells with 8; three tables for a product without samples), the two grid formats, what to know before using the data, and the provenance. The parts of a README that belong to one request (the region as resolved, the months, the checks) stay in the `README.txt` of each download. The suite after them: 1,989 assertions, 0 failed, 0 skipped (173 in `test-data-page.R`, 131 in `test-modules.R`; 490 in `test-export.R`, not edited). He reviewed the page that evening: "the updates look good". The section as it stands at step 4 is in `figures/data_box_1500x3600.png`.

### Step 4: the bounding box by its coordinates (24 and 25 Nov 2026)

**The code.** `R/region.R`: the box (`region_box()`), its form on the command line (`region_parse()`, `region_arg()`), its mark in the names of a download and its words (`region_tag()`, `region_label()`, `region_given()`), why a box cannot be used (`box_refusal()`), the box resolved to cells (`region_resolve()`), the rule on a point (`region_holds()`), and the samples a rounding step outside a box (`region_near_samples()`). `R/mod_data.R`: the choice of the region and the four fields, the request of a box, the message that draws the region (`region_message()`), and the opening state `WFS_PORTAL_OPEN=data:box:<west>,<east>,<south>,<north>`. `www/region.js`, new: the overlay over the map. `R/app_ui.R`: the script. `www/portal.css`: the overlay and the fields. `scripts/export.R`: `--region box:<west>,<east>,<south>,<north>`. `R/export_data.R`: one sentence of the README. `DESCRIPTION` and `R/packages.R`: `shiny (>= 1.11.0)`. The tables, the grids and the check before delivery were written against a resolved region at steps 1 and 2 and take a box as they took the whole domain: `R/data_tables.R` and `R/data_grids.R` are not edited.

**The rule.** A box is four numbers in decimal degrees, west, east, south and north, west of Greenwich negative. A grid cell belongs to it when its center lies inside, the four edges included; land and the water without data are in no table, as for the whole domain. A sample belongs by its own longitude and latitude, compared as the bundle stores them, with no tolerance, so a sample may lie in the box while the center of its cell does not. The grids are cropped to the box's window, the smallest rectangle of whole cells around its cells; a cell of the window without data is NODATA in an ASCII grid and missing in the NetCDF file.

**A box that cannot be used is refused with its reason.** The page shows the reason in place of the summary line, draws the box in red and hides the Download button; the command line stops with the same sentence (`Rscript scripts/export.R redtide data 201809 --region box:83.5,-82,26.5,28`). On the real grid:

| given (west, east, south, north) | the answer |
|---|---|
| an empty field, or text | "The box needs four numbers, west, east, south and north: west missing or not a number" |
| -200, -82, 26.5, 28 | "A longitude lies between -180 and 180" |
| 26.5, 28, -83.5, 95 | "A latitude lies between -90 and 90: are the longitudes and the latitudes swapped?" |
| 83.5, -82, 26.5, 28 | "The west edge (83.5) must be west of the east edge (-82): longitudes west of Greenwich are negative (the grid runs from -87.5 to -81)" |
| -82, -83.5, 26.5, 28 | "The west edge (-82) must be west of the east edge (-83.5): of two negative longitudes the west one is the larger number without its sign" |
| -83.5, -82, 28, 27 | "The south edge (28) must be south of the north edge (27)" |
| 82, 83.5, 26.5, 28 | "The box lies outside the grid (longitude -87.5 to -81, latitude 25 to 30.5): longitudes west of Greenwich are negative (the grid runs from -87.5 to -81)" |
| 26.5, 28, -83.5, -82 | "The box lies outside the grid (longitude -87.5 to -81, latitude 25 to 30.5): are the longitudes and the latitudes swapped?" |
| -83.5, -82, 31, 32 | "The box lies outside the grid (longitude -87.5 to -81, latitude 25 to 30.5)" |
| -83.03, -83.01, 27.01, 27.03 | "The box holds no cell center: a cell belongs to a box when its center is inside (the nearest center is at longitude -83.041666666666671, latitude 27.041666666666668)" |
| -82, -81.5, 27.5, 28 | "The box holds no grid cell with data: its 36 cells lie on land or on water without data" |

A box that can be used may carry a note, shown under the summary line and printed in the README: -90, -85, 24, 27 gives 720 cells and "The box reaches beyond the grid (longitude -87.5 to -81, latitude 25 to 30.5) and ends at its edge."; -83.5, 82, 26.5, 28, the east edge without its minus sign, gives the 231 cells of the test box in a window of 30 by 18 and, after that note, "The east edge (82) lies east of Greenwich: longitudes west of Greenwich are negative."

**The test box**, Tampa Bay to Charlotte Harbor: longitude -83.5 to -82, latitude 26.5 to 28 (`test-region-box.R`). It holds 231 grid cells with data, 17,577 km2, and 93 land cells, in a window of 18 by 18 cells whose edges are the box's own, since they fall on cell edges. Over the 502 months it holds 115,918 samples, 83,862 on water cells and 32,056 at coastal stations. Four more samples are stored one floating-point step outside an edge: three at latitude 28.000000000000004 (March and May 1989) and one at 26.499999999999996 (August 2018, a count of 7,389,480 cells/L). Compared as stored they are out, as the pipeline put them in cells whose centers lie outside the box (cells 2317 and 3808); compared at six decimals they would be in, 115,922 in all. The README of a download says so where there are any: "Not among them: 4 samples stored a rounding step outside an edge of the box (within 0.0000005 degrees of it); a sample belongs to the box by its position as the bundle stores it."

**A download of the test box**, for 2018 with every item: 30 files, 86,273 bytes (`box_figure_issue3.R` makes it and prints what its files hold).

| file | holds |
|---|---|
| `redtide_monthly_201801-201812_box_83.5W-82W_26.5N-28N.csv` | 12 rows, the 37 columns recomputed from the box's cells and samples. September 2018: `n_cells` 231, `exposure` 159766772.265625, `n_pos` 158, `max_cells` 7746619 at `max_cell` 2864, `n_samples` 546 (398 on water cells, 365 above zero) |
| `redtide_values_201801-201812_box_83.5W-82W_26.5N-28N.csv` | 2,772 rows: the 231 cells in each of the 12 months, 870 values above zero |
| `redtide_samples_201801-201812_box_83.5W-82W_26.5N-28N.csv` | 5,493 rows, longitude -83.47994 to -82.000728 and latitude 26.500277999999998 to 27.999800000000004: 3,728 on water cells, 1,765 coastal; 1 more a rounding step outside |
| `redtide_grid_box_83.5W-82W_26.5N-28N.csv` | 231 rows, centers from -83.458333333333329 to -82.125 and from 26.541666666666668 to 27.958333333333332 |
| `ascii/redtide_values_<yyyymm>_box_83.5W-82W_26.5N-28N.asc` | 12 grids with their `.prj`: `NCOLS 18`, `NROWS 18`, `XLLCORNER -83.5`, `YLLCORNER 26.5`; in September 2018, 231 cells of 324 with a value, their sum the table's exposure |
| `redtide_values_201801-201812_box_83.5W-82W_26.5N-28N.nc` | 37 KB: 12 months on 18 latitudes by 18 longitudes, the same numbers on the same cells as the ASCII grids; its `region` attribute states the box as given and as resolved |
| `README.txt` | under Region: the box as given, the rule, "As resolved: 231 grid cells with data, 17,577 km2, within the rectangle of whole cells from longitude -83.5 to -82 and latitude 26.5 to 28 (18 columns by 18 rows of the grid).", "Not in the tables: 93 land cells and 0 water cells without data (the Atlantic-side box).", and the samples by the type of their cell |

The names of a box download carry the box (`box_83.5W-82W_26.5N-28N`), so a download of a box never replaces one of the whole domain in a folder.

**From the command line** (`Rscript scripts/export.R redtide data ... --region box:-83.5,-82,26.5,28`; the files are under `hoard/checkpoint_D/`):

| arguments | the download | time | size |
|---|---|---|---|
| `201809 --items monthly,values` | 1 row, 231 rows and the grid cells | 0.3 s | 10 KB |
| `201801 201812 --items monthly,values,samples,ascii,netcdf` | everything for 2018: 30 files | 0.6 s | 84 KB |
| `all` | the monthly table of the whole record, 502 rows, and the grid cells | 0.3 s | 33 KB |
| `all --items monthly,values,samples` | 502, 115,962, 115,918 and 231 rows | 2.6 s | 1,074 KB |
| `all --items ascii,netcdf` | 502 grids of 18 by 18 with their `.prj`, and the NetCDF file | 2.7 s | 561 KB |
| `all --items monthly,values,samples,ascii,netcdf` | everything for the whole record: 1,010 files | 5.0 s | 1,628 KB |

For the whole domain the last row took 22.1 s and 10,152 KB (step 2). A box written with three numbers stops with "A box is written box:<west>,<east>,<south>,<north>, as in box:-83.5,-82,26.5,28", and an unknown region with "Unknown region: moon (available: domain, box:<west>,<east>,<south>,<north>)".

**The page.** Region is a choice: "The whole domain: every grid cell with data" or "A bounding box, by its coordinates". The box has four fields, West, East, South and North, which open on the grid's own edges (-87.5, -81, 25, 30.5) and report when Enter is pressed or the field is left, so a half-typed number is not judged; under them a hint ("Decimal degrees; west of Greenwich is negative. The grid runs from -87.5 to -81 and from 25 to 30.5. A cell is in the box when its center is; a sample by its own position."). The summary line names the box ("... 231 grid cells in the box 83.5W to 82W, 26.5N to 28N"), and the series under the map is the box's ("Total exposure in the box 83.5W to 82W, 26.5N to 28N"). Over the map lies an overlay (`www/region.js`), an svg in fractions of the image: a veil over every cell the box does not hold, land among them, and the box as typed, dashed, red when it is refused. The server decides which cells a box holds and sends them with the box (`region_message()`); the browser draws what it is told. Back on the whole domain the overlay empties and the fields keep their numbers. The module still updates no input.

![The Data Export page opened on the test box, in a window of 1500 by 1100 px](figures/data_box_1500x1100.png)

**In headless Chrome** (Chrome 158, the driver page `hoard/browser_check/box_check.html`, a window of 1500 by 1100):

| step | seen |
|---|---|
| the page opens | the whole domain chosen, the four fields hidden, nothing drawn over the map |
| "A bounding box" chosen | the fields show -87.5, -81, 25 and 30.5; "3,782 grid cells in the box 87.5W to 81W, 25N to 30.5N"; the veil leaves 3,782 cells clear |
| West typed, Enter pressed | "828 grid cells in the box 83.5W to 81W, 25N to 30.5N" |
| "-8" typed into East, the field not left | the summary does not change |
| East, South and North typed, each field left | "231 grid cells in the box 83.5W to 82W, 26.5N to 28N"; the Download button shown; the series drawn; the veil leaves 231 cells clear |
| the overlay measured at three sizes of the page (1480 by 1000, 1080 by 780 in one column, 1880 by 1100) | the overlay's frame is off the image by 0.015 px at most; the box as drawn is off its place on the map by 0.012 px at most; of the 5,148 cell centers none is on the wrong side of the veil, against the cells the driver works out for itself from the grid |
| 83.5 typed for West | the refusal of the missing minus sign, in the refusal's colors; the box drawn in red, no veil, the Download button hidden |
| West emptied | "The box needs four numbers ...: west missing or not a number"; nothing drawn |
| a box on land, then a box between the cell centers | each refused with its sentence of the table above, the box drawn in red |
| South and North in the wrong order | refused with its sentence |
| -90, -85, 24, 27 | 720 cells, the note of a box that reaches beyond the grid, the Download button shown |
| 82 typed for East | the 231 cells and the two notes |
| 2018, everything, the test box | the link fetched inside the page: status 200, `redtide_data_201801-201812_box_83.5W-82W_26.5N-28N.zip`, `application/zip`, 86,273 bytes, the size of the same download from the command line |
| the whole domain chosen, then the box again | the fields hidden and nothing drawn; then the fields with their numbers and the 231 cells |

No script error in the run. One console line, when the driver changed the size of the page: the browser's notice "ResizeObserver loop completed with undelivered notifications". The screenshots of the page opened on the test box are under `figures/` (`data_box_1500x1100.png`, `data_box_1100x800.png`, `data_box_1900x1200.png`, and the whole page in `data_box_1500x3600.png`); no console line in those runs.

**The figure drawn from a download** (`box_figure_issue3.R`, from the files of the download of 2018 alone; the grid around the box is the product's, for orientation). Left: the 231 cells of the grid table and the 5,493 samples at their own positions, all inside the box as given. Middle and right: the map of September 2018 from the ESRI ASCII grid and from the NetCDF file, each placed by what the file says of itself: 18 by 18 cells that end at the box's edges, missing on land. Every cell of the cell values and of the grids lies in the box and is a cell of the grid table, with the product's values; no sample's cell has its center outside the box.

![The download of the test box for 2018: its grid cells and samples, and the map of September 2018 from its two grid files](figures/box_83.5W-82W_26.5N-28N.png)

**Checks.** The suite: 2,291 assertions, 0 failed, 0 skipped (264 in `test-region-box.R`, new; 204 in `test-data-page.R`, 15 in `test-packages.R`, 45 in `test-region.R`; 490 in `test-export.R`, not edited). The checks that the data of a box lie within the box (`test-region-box.R`): edges exactly on cell centers, where those cells are in, and a hair inside them, where they are out; a box smaller than a cell, around a center and between centers; a box over land, over water without data and partly outside the grid; 25 seeded random boxes on the fixture and 25 on the real grid against a plain loop over the cells; each of those boxes and the rest of the domain summing to the whole domain's exposure and cells above zero; four quadrants of the real grid that hold every sample once and every data cell once; and a download of a box on the fixture whose check refuses a row from outside the box ("mini_values_202401-202402_box_82.9W-82.5W_26.25N-26.5N.csv: a cell outside the region"). The cache: `scripts/prerender.R redtide` reports 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and under `3d4bbc34` (1,507 files).

**Changes to the plan.**
- The overlay marks the region with a veil over the cells outside it and the box as typed, in place of the outline of its cells and a hatch; Holden approved the look at checkpoint D. Its svg is in fractions of the image, not in its pixels.
- The plan's graticule at whole degrees and the readout of the pointer's longitude and latitude (4.7) were not built at the commits of step 4: Holden asked at checkpoint D what they are, saw them as a preview and kept both (the paragraph on the graticule and the readout below).
- No `R/mod_region.R`: the region's inputs and its message are a few lines of `R/mod_data.R`. Item 15 of the checklist names that file alone.
- `check_packages()` has a fourth argument, `minimum`: an older shiny stops the app's start with the version installed, the version needed and the line that installs it.
- A longitude typed without its minus sign has a hint of its own in the refusals, and a note when the box can still be used (the east edge alone).
- The fields report on Enter or on leaving the field (`updateOn = "blur"`). By Shiny's rule for such a field (read in its script, not tried with a mouse), a change made while the field holds the focus, the small arrows of a number field among them, is read when the field is left.

**Checkpoint D (Holden, 25 Nov 2026).** Put to him: the page with the box, a download of the whole record for the test box, the refusals and the checks. His answers: "I've downloaded a few different boxes, and they appear to work"; "The dashed box is good; well done with the design"; the word to commit; and a request to have the graticule and the readout explained.

**For later (Holden, 25 Nov 2026).** Once the regional downloads are finished, the Dashboard gets a similar choice of a region. It is not a step of this issue; `region_resolve()`, the message of the region and the overlay are written so that another page can use them.

**After checkpoint D: the graticule and the readout** (5bea6af; `www/region.js`, `www/portal.css`). The map of the page has no scale of longitude and latitude, so the numbers of a box could only be found by trying. With a box chosen, the map now carries the lines of longitude and latitude at whole degrees (the graticule), each with its number at the map's lower edge (-87 to -82) or right edge (26 to 30); a line that would fall on the map's frame is left out. Under the map, for any region, one line reads the longitude and latitude under the pointer to two decimals, in the form the fields take ("Longitude -83.00, latitude 27.50"), and "Point at the map to read a longitude and a latitude." while the pointer is elsewhere (the readout). Both are drawn in the browser from the plot region of the image that the region's message carries; nothing goes to the server. Holden saw them as a preview on 25 Nov 2026 and kept both, with one change: the numbers "a bit lighter" and the lines "lighter". They are a medium gray for the numbers (60% of black, #666) and a light gray for the lines (20% of black); his examples, "gray60" for the text and "gray20" for the lines, are read as percentages of black, since R's `gray20` is darker than the lines were. In headless Chrome (the box check, extended): with the whole domain no line is drawn and a pointer at -84.25, 28.6 reads "Longitude -84.25, latitude 28.60"; with the test box the lines stand at -87 to -82 and 26 to 30 and each of the 11 numbers is within 0.003 px of its line's place, at the three sizes of the page; a pointer at -83, 27.5 reads "Longitude -83.00, latitude 27.50", at the grid's northwest corner "Longitude -87.50, latitude 30.50"; on the color scale, on the map's title and off the map the line shows its hint.

![The graticule over the map and the readout under it, a pointer drawn at -83, 27.5](figures/graticule_readout_1500x1100.png)

### Step 5: drawing the box on the map (25 Nov 2026)

**The code.** `www/draw.js`, new: the pointer handlers of the map, the snap to whole cells and the writing of the four fields. `R/mod_data.R`: the choice reads "A bounding box: typed, or drawn on the map", a second hint under the fields ("Or draw it: drag across the map, and the box takes the whole grid cells under the drag."), and the map's wrapper names the page's inputs to the script (`data-prefix`). `R/app_ui.R`: the script. `www/portal.css`: the crosshair and the rectangle of a drag; the four fields a little wider and without the small arrows, so that a number of four decimals shows whole. Nothing changes on the server: a drawn box reaches it as four typed numbers.

**How it works.** While "A bounding box" is chosen, a drag on the map, with a mouse, a finger or a pen (pointer events), draws a blue rectangle that follows the pointer, snapped outward to the edges of the grid's cells, so it always shows the whole cells the box will take. When the pointer is released the script writes the four fields, west, east, south and north, to four decimals rounded outward (an edge at -84.08333... reads -84.0834 as the west edge), and the fields report as typed numbers do; the server answers with the cells of the box, and the dashed box and the veil replace the rectangle. Nothing is sent while the pointer moves, and the module still updates no input: drawing is another way of typing. A drag shorter than 4 px is a click and draws nothing; Escape abandons a drag; a drag that leaves the map ends at the grid's edge; a drag that starts on the title or the color scale is not a drag on the map. With the whole domain chosen the map takes no drag, and a finger on it scrolls the page as before; with a box chosen a finger on the map draws. During a drag the readout's line shows the box under the pointer ("West -84.6667, east -83.1666, south 28.75, north 29.9167 (18 by 14 cells)"). The names of a drawn box's download carry its four numbers (`redtide_data_202601-202610_box_84.0834W-83.25W_26.8333N-27.3334N.zip`).

![A box being drawn: the rectangle under the pointer, on whole cells, and its edges in the readout's line](figures/draw_dragging_1500x1100.png)

**Why four decimals outward are safe** (`test-region-box.R`): for 40 seeded rectangles of whole cells on the fixture and 40 on the real grid, the box written from the rectangle's edges holds exactly the rectangle's cells, holds the rectangle itself, and is larger than it by less than 0.0001 degrees.

**In headless Chrome** (Chrome 158, the driver page `hoard/browser_check/draw_check.html`, which sends pointer events to the map; no console line in the run):

| step | seen |
|---|---|
| the whole domain chosen | the map takes no drag (the cursor is the usual one); a drag draws nothing and reports nothing |
| "A bounding box: typed, or drawn on the map" chosen | the cursor is a crosshair, a finger on the map does not scroll the page (`touch-action: none`), the hint shown |
| a drag from -83.42, 27.93 to -82.07, 26.57 (108 by 122 px), the pointer still down | the rectangle stands at -83.5, -82, 26.5 and 28; the fields still read -87.5, -81, 25, 30.5; nothing reported to the server |
| the release | the fields read -83.5, -82, 26.5, 28; four inputs reported; "231 grid cells in the box 83.5W to 82W, 26.5N to 28N"; the rectangle gone, the box dashed |
| a drag from -84.03, 27.31 to -83.26, 26.88 | the rectangle at -84.083, -83.250, 26.833 and 27.333; the fields -84.0834, -83.25, 26.8333, 27.3334; 60 cells in the summary, 60 counted by the driver from the grid |
| the same drag from the other corner | the same box; nothing reported, since the fields hold it |
| a click, then a drag of 3 px | nothing drawn, nothing reported |
| Escape during a drag | the rectangle gone; nothing reported at the release |
| a drag from -82.5, 25.6 beyond the lower right corner of the map | the fields -82.5, -81, 25, 25.6667; 134 cells, 134 counted |
| a drag that starts on the color scale | nothing |
| a finger (pointer type touch), the first drag again | the same fields, four inputs reported, 231 cells |
| the same box drawn again | nothing reported |
| North typed after drawing (27.5) | 164 cells: typing works as before |
| a box drawn while West holds the focus with "-8" half typed | the fields take the drawn box; 60 cells |
| the download of the drawn box | fetched: `redtide_data_202601-202610_box_84.0834W-83.25W_26.8333N-27.3334N.zip`, 5,289 bytes |

The check of the whole page of step 3 (the navbar, "All months available", the refusals, the two downloads of the whole domain with their 93,739 and 412,893 bytes, the month keys on both pages) passes unchanged with the two scripts in the page, without a console line.

**Are the data accurate? (Holden's question at checkpoint E.)** Every download is read back and checked against the bundle before it is delivered (step 1), and the tests cover that check; what had not been done was a check from outside the portal's code, and one against the pipeline's own files. `data_accuracy_issue3.R` does both. It makes downloads from the command line as a user would (the test box for the whole record with every item, and the monthly tables of four boxes that divide the grid between them), reads their files in base R, reads the bundle in base R as its SCHEMA.md says, and reads the pipeline's own ASCII maps and sample table from the RedTideMaps clone. Its 23 checks pass:

| what | compared | differing |
|---|---|---|
| the cells of the box, found by a plain filter of `grid.csv`, with the grid table and its columns | 231 cells, 1,617 numbers and flags | 0 |
| the cell values with the bundle's values | 115,962 values (16,165 above zero) | 0, to the last digit |
| the cell values with the pipeline's ASCII maps, `out/5min/ecospace_ascii/sdmTMB_log__<yyyymm>.asc`; the 502 files are the ones the bundle was built from, by the md5 it records for each | 115,962 values in 502 months | 0 |
| the ESRI ASCII grids of the download: the place of each value by the header, the bundle's values, and the pipeline's ASCII map over the grid's window, NODATA for NODATA | 162,648 cells in 502 grids, three times | 0 |
| the NetCDF file with the bundle's values, missing elsewhere | 162,648 numbers | 0 |
| the monthly table, every column recomputed in the script from the download's own cell values and samples by the README's definitions (the five columns on how a map was made: the bundle's summary) | 37 columns by 502 months, 18,574 entries | 0 |
| the samples with the bundle's, filtered in the script by their own longitude and latitude; the type of each sample's cell from `grid.csv` | 115,918 rows, 579,590 numbers | 0 |
| the samples with the pipeline's own table of filtered FWC samples, `FWC HAB data 19800102-20261021_filtered.Rdata` (183,402 rows), the file the bundle names | 115,918 rows | 0 |
| four boxes that hold every data cell once, summed month by month, with the pipeline's summary of the whole domain: 11 map columns, the maximum and its cell, 8 sample columns (the 93 samples just north of the grid added back) | 5,522 and 4,016 entries, and the maximum of 502 months | 0 |

With `--tamper` the script raises one cell value by 1 cell/L after reading it, and three checks fail as they must: the value against the bundle, the value against the pipeline's ASCII map, and the exposure and the mean of that month in the monthly table. So the downloads of a box hold the pipeline's map values and the FWC samples exactly as the pipeline delivered them, and the table's numbers follow from them by the README's definitions. What this does not show: whether the maps are right as estimates of red tide (they are model products; the README of every download says so), and the pipeline's own filtering of the FWC data, which is the pipeline's to check. The month of the test box's highest exposure, for a reader who wants a number to look up: February 1996, 341,425,981 cells/L over 49 cells above zero, the highest cell value 52,343,756 cells/L, 163 samples with a highest count of 197,656,000 cells/L.

**Checks.** The suite: 2,546 assertions, 0 failed, 0 skipped (509 in `test-region-box.R`, 214 in `test-data-page.R`; 490 in `test-export.R`, not edited). `test-data-page.R`: the wrapper's `data-prefix`, the hint, the scripts `region.js` and `draw.js` in the page, and `draw.js` writing the fields in the browser with no message to or from the server of its own. The cache: 0 months rendered and 502 up to date under each key.

**Changes to the plan.**
- No throwaway page for the pointer handlers first: the drag was built on the page with pointer events and checked with events sent to it, a mouse and a finger; Holden tried a real mouse and a touch screen at checkpoint E.
- The drawing is in its own script, `www/draw.js`, beside `www/region.js`, which draws what the server says.
- The fields take the snapped edges to four decimals outward, not the cell edges in full (-84.08333333333333).
- The rectangle shows the snapped box during the drag, so nothing jumps at the release.
- The four fields have no small arrows.

**Checkpoint E (Holden, 25 Nov 2026).** Put to him: the preview of the graticule and the readout, the drawing of the box, and a note that the series' axis reads in powers of ten for a quiet box. His answers: keep the graticule and the readout, with the lighter numbers and lines; "Clicking-and-dragging and dragging a finger on a touch screen both work"; the downloads work, and "Have you checked that the data is accurate?" (the paragraph above); the series' axis is fine as it is; commit, and on to step 6.

### Step 6: a free region (25 Nov 2026)

**The code.** `R/region.R`: the free region, a set of grid cells (`region_cells()`), from the page's field (`region_mask()`) or from a file (`read_cells_file()`, `cells:<file>` on the command line), its mark in the names (`cells_` and the first eight characters of the md5 of its list), its refusals, and its rule in `region_holds()`. `R/data_tables.R`: the region file (`region_table()`, `grid_cell_type()`), its description and its columns. `R/export_data.R`: the region file in a download of a free region, in its check before delivery and in its README. `R/mod_data.R`: the third choice of the region, the tools and their settings, the field that holds the region, the request, the message for the overlay, and the opening states `WFS_PORTAL_OPEN=data:cells` and `data:cells:<west>,<east>,<south>,<north>`. `www/draw.js`: the lasso and the brush beside the drawn box. `www/region.js`: the outline of a free region; the graticule with it. `www/portal.css`. `scripts/export.R`: `--region cells:<file>`. The tables, the grids and the check were written against a resolved region and take a free region as they took a box: `R/data_grids.R` is not edited.

**The region.** A free region is a set of grid cells, whatever made it. A grid cell belongs to it when it is listed; a sample when the grid cell it falls in is listed, so a land cell brings the samples of its coastal stations and no map value. Land and the water without data are in no table, as for every region; the grids cover the region's window, the smallest rectangle of whole cells around its cells. Its downloads are named for the list: `redtide_data_201801-201812_cells_c298dffc.zip`, the eight characters the start of the md5 of the list written as "12,13,40", so the same region has the same name on every machine, and two different regions share a name only if those eight characters coincide (one chance in 4.3 billion for a pair). The zip carries one more file, the region file (`redtide_region_cells_c298dffc.csv`: `cell, row, col, lon, lat, cell_type`, with the type water, land or no_data), the region as given; the grid table lists the cells with data among them. The same file gives the region to the command line: `Rscript scripts/export.R redtide data 201801 201812 --region cells:redtide_region_cells_c298dffc.csv` (any CSV file with a column `cell`, the grid table of a download among them, or a file of cell numbers).

**A free region that cannot be used is refused with its reason**, on the page in place of the summary line (its outline in red, no Download button) and on the command line. On the real grid:

| given | the answer |
|---|---|
| nothing drawn yet, or the region cleared | "The free region holds no cell yet: outline or shade it on the map" |
| land alone: 49 cells under a lasso | "The free region holds no grid cell with data: its 49 cells lie on land or on water without data" (the same sentence with 93 for a file of the test box's 93 land cells) |
| a file with 0, 2864 and 5149 | "The free region lists 2 entries that are not a cell of this grid (the cells are the whole numbers from 1 to 5,148)" |
| a text in the page's field that is not this grid's list | "The free region is not a list of this grid's 5,148 cells: draw it again" |
| a file without a column `cell`; an empty file; no such file | "The file of cells has no column named cell: no_column.csv"; "The file of cells lists no cell: empty.txt"; "No such file of cells: ..." |

A region with land cells among its cells carries a note, under the summary line and in the README: "93 of its cells lie on land or on water without data: no map value there; the samples taken in them are included."

**The page.** A third choice of the region, "A free region: outlined or shaded on the map", with two tools. The lasso: drag an outline around an area, and the cells whose centers lie inside it are taken; a click takes the cell under the pointer, and an outline around no center the cells it runs through. The brush: drag over the map, and the cells it passes over are taken, in a width of 1, 3 or 5 cells. Each stroke adds its cells to the region or, with "Erase from it", takes them from it; "Undo" puts back the region as it was before the last stroke (and before a Clear), and "Clear" empties it. While a stroke is under way the lasso's outline or the brush's cells show in blue (red for a stroke that erases); at its end the region is written once into a field of the page that is not shown, one character per cell, which reports as a typed text does; the server answers with the cells it will export, and the overlay draws the region's outline, dashed, along the cells' edges, the veil over every cell the region has no data for, and the graticule. Nothing goes to the server while the pointer moves, and the module still updates no input. A mouse, a finger and a pen are the same pointer events as for the drawn box. The summary line names the region ("... 231 grid cells in the free region of 324 cells"), and so does the series under the map ("Total exposure in the free region of 324 cells").

![The lasso under way: its outline in blue, nothing sent yet](figures/free_lasso_drawing_1500x1100.png)

![After the release: the region's outline along the cells' edges, its land cells under the veil, and the summary of its download](figures/free_lasso_released_1500x1100.png)

![The brush, 3 cells wide, adding to a region](figures/free_brush_drawing_1500x1100.png)

**In headless Chrome** (Chrome 158, the driver page `hoard/browser_check/free_check.html`, pointer events sent to the map; no console line in the run):

| step | seen |
|---|---|
| "A free region" chosen | the tools shown (the lasso chosen, Undo and Clear), the field of the cells not shown; the map takes a stroke (crosshair, no scrolling by a finger); "The free region holds no cell yet: outline or shade it on the map" in the refusal's colors; no Download button; the graticule drawn |
| the lasso around -83.49 to -82.01, 26.51 to 27.99, the pointer still down | the outline shown, 25 points; nothing reported; the field still empty |
| the release | the field holds 324 cells, 231 with data, the driver's own count for that rectangle; one input reported, the 5,148 characters of the field; "231 grid cells in the free region of 324 cells" with the note on its 93 land cells; the outline of 324 cells, 231 clear of the veil |
| the brush, 3 cells wide, from -85.5, 27.5 to -84.5, 27.5 | 36 cells shaded while the pointer is down, nothing reported; at the release 360 listed, 267 with data, one input reported, and the summary follows |
| Erase, the brush 1 cell wide, on one cell | 1 cell in red; 359 listed |
| Erase, the lasso around the region's northwest corner | the outline in red; 36 cells leave: 323 listed, 230 with data |
| Undo, Undo | 359 listed, then 360 |
| Clear | no cell; the refusal; no Download button |
| Undo after Clear | 360 listed, 267 with data again |
| a click of the lasso | 1 cell more |
| a finger with the brush 5 cells wide | 59 cells; 420 listed, 327 with data |
| Escape during a stroke; a stroke that starts on the color scale | nothing changes, nothing reported |
| 2018, everything | "5 CSV files, 12 ESRI ASCII grids and 1 NetCDF file in one zip ... 327 grid cells in the free region of 420 cells"; fetched: `redtide_data_201801-201812_cells_c298dffc.zip`, 101,428 bytes, 31 files |
| the lasso over land alone | 49 cells, none with data: "The free region holds no grid cell with data: its 49 cells lie on land or on water without data"; the outline in red; no Download button |
| the whole domain, then the free region again | nothing drawn and no stroke taken; then the region as it was |

**The browser's download and the command line's.** The driver reads the list of the fetched zip (the name, the size and the checksum of each file) and the 420 cells of the page's field; the same cells in a file, given to the command line with the same months and items, make a zip of the same name with the same 31 files, 29 of them the same by size and checksum. The two others, the README and the NetCDF file, are 32 bytes longer from the command line: they name the file the list was read from (" read from cells_of_the_page.csv").

**From the command line** (`Rscript scripts/export.R redtide data ... --region cells:cells_of_the_box.csv`, the 324 cells whose centers lie in the test box; the files are under `hoard/checkpoint_F/`):

| arguments | the download | time | size |
|---|---|---|---|
| `201809 --items monthly,values` | 1 row, 231 rows, the grid cells and the region's cells | 0.3 s | 13 KB |
| `201801 201812 --items monthly,values,samples,ascii,netcdf` | everything for 2018: 31 files | 0.7 s | 86 KB |
| `all` | the monthly table of the whole record, 502 rows, the grid cells and the region's cells | 0.4 s | 35 KB |
| `all --items monthly,values,samples` | 502, 115,962, 115,909, 231 and 324 rows | 2.7 s | 1,076 KB |
| `all --items ascii,netcdf` | 502 grids of 18 by 18 with their `.prj`, and the NetCDF file | 2.6 s | 545 KB |
| `all --items monthly,values,samples,ascii,netcdf` | everything for the whole record: 1,011 files | 5.0 s | 1,613 KB |

The download of 2018 (88,078 bytes): the monthly table with the box's numbers for September 2018 (`n_cells` 231, `exposure` 159766772.265625, `n_pos` 158, `n_samples` 546); 2,772 cell values; 5,493 samples (3,728 on water cells, 1,765 coastal); the grid table of 231 rows; the region file of 324 rows (231 water, 93 land); 12 grids of 18 by 18 from `XLLCORNER -83.5`, `YLLCORNER 26.5`; the NetCDF file of 37,511 bytes. Its README states the region ("As given: a free region, a list of 324 grid cells read from cells_of_the_box.csv; the region file of the download lists them, and cells_bf74dcc7 in the names of the files marks this list."), the rule, the region as resolved (231 grid cells with data, 17,577 km2, 18 columns by 18 rows) and, among the checks, "The region's file lists its 324 cells, each with its center and its type; those of type water are the cells of the grid table." and "The samples table holds 5,493 rows: the bundle's samples of the region in these months, each in the region by the grid cell it falls in." The download's own region file, given back as `--region cells:redtide_region_cells_bf74dcc7.csv`, makes the same download: the same names, 29 of the 31 files the same by size and checksum, the README and the NetCDF file naming the other file.

**The data of a free region** (`test-region-cells.R`, `data_accuracy_issue3.R`). A free region made of the cells of a box holds the box's data: on the fixture and on the real grid, the same cells, window, grid table, monthly map columns and grid values. For the test box on the real record (the accuracy script, from the command line): the region file lists the 324 cells with their types (231 water, 93 land); the 115,962 cell values are the box's, row for row; the monthly table equals the box's in the 28 columns that do not count samples (14,056 entries); and its 115,909 samples are the bundle's samples whose grid cell is listed. The box holds 9 more, on its south and east edges: a box takes a sample by its own position, a list of cells by its cell. The script's 28 checks pass (23 at step 5; the 5 of the free region are its ninth part).

**Two wordings corrected** (dfe4c2d, a38aa98), found while the command line was run for this section. The README's sentence on the samples table ended "each in the region by its own coordinates" for every region; for a free region it now reads "by the grid cell it falls in", which is its rule (the check itself was right). An empty file of cells stopped the command line with the page's sentence about the map; it now stops with "The file of cells lists no cell: empty.txt".

**Checks.** The suite: 2,739 assertions, 0 failed, 0 skipped (131 in `test-region-cells.R`, new; 275 in `test-data-page.R`, 194 in `test-data-tables.R`; 490 in `test-export.R`, not edited). The drawn box, the typed box and the whole page pass their browser checks again with the rewritten `www/draw.js`. The cache: 0 months rendered and 502 up to date under each key.

**Changes to the plan.**
- Both tools were built on the page for Holden to try, in place of throwaway prototypes; the cell-set region behind them is the same for either, and both are kept.
- The region is the text of a field of the page, written in the browser, not a custom input of the script: it reports as a typed text does, and the tests set it as any input.
- The region file lists every cell given, with its type; the grid table keeps the cells with data.
- The overlay draws the outline of the cells as given and the veil over the cells without data, as it does for a box.

**Checkpoint F (Holden, 25 Nov 2026).** Put to him: the two tools on the page, three pictures, the log of the strokes, the download of a drawn region, and the data check extended to a free region. His answers: "Both tools work. Please keep both."; the word to commit; on to step 7; and, after this issue, a sub-issue that brings similar capacities to the interactive Dashboard (his note at checkpoint D).

### Step 7: the repository README, the last checks, the pull request ready (25 Nov 2026)

**The repository README** (`README.md`). The status; the three pages of the navbar; a section of its own, "The Data Export page and the data downloads" (the page, the files of a download, the three regions, the check before delivery, the command line, the check of the data); the preset's `export$max_rows` and the opening states `WFS_PORTAL_OPEN=data...`; the layout of the repository; the tests; the attribution in a download; `ncdf4` under Deployment. Two lines that had stayed as they were before checkpoint C are corrected: the sidebar's button is "Export Maps", and the palette toggle stands under the month buttons. Two comments in the code follow: the head of `R/mod_data.R` names the free region, and `region_tag()` in `R/region.R` says when two regions can share a name.

**The issue's tasks, and where each is met.**

| task of the issue | met by |
|---|---|
| 1. The tables and maps to export; the time series with the total exposure and other metrics, with columns for year-month, year and month | the monthly table of 37 columns, the cell values, the samples, and the maps as ESRI ASCII grids and as one NetCDF file (in place of the GeoTIFF the issue names: P4); every table leads with `year_month` (YYYY-MM), `year` and `month` (steps 1 and 2) |
| 2. All data, every grid cell with its latitude and longitude, or aggregated by year and month | the cell values, a row per cell and month with the cell's center, and the monthly table, a row per month (P3: no yearly table) (step 1) |
| 3. The whole domain on an interactive page with "All months available"; then a bounding box by its coordinates, with checks that the exported data lie within the box | the Data Export page (step 3); the box typed into four fields, the checks of `test-region-box.R` and the check of every download before it is delivered (step 4); the data of a box checked against the pipeline's own files (step 5) |
| 4. A box the user draws | a drag across the map, with a mouse, a finger or a pen (step 5) |
| 5. If possible, a free region: a lasso, or shading a region | both, the lasso and the brush, with the same downloads and a file that lists the region's cells (step 6) |

**The plan's verification read against the tests** (33b5874). One item of the plan's section 6 had no test: "three regions in a burst leaving the last", on `shiny::testServer`. The module is now tested with a box (its summary, the message of its overlay, the name of its download) and with three regions set one after the other, where the message that stays is the last region's (`test-data-page.R`, 285 assertions, 10 more). Until then the module was tested with the whole domain and a free region, and a box through `data_request()` and `region_message()` alone.

**The last checks, at the final code.**

| check | result |
|---|---|
| the suite | 2,749 assertions, 0 failed, 0 skipped, in 35 s (1,046 before this issue); `test-export.R` not edited, 490 |
| the dataset's suite | 337, 0 failed, in 4 s |
| the files the plan lists as not changed | none differs from `main`: `R/export.R`, `R/plot_*.R`, `R/cache.R`, `R/style.R`, `R/mod_map.R`, `config/style/redtide.json`, `www/panels.js`, `www/hover.js`, `www/keys.js`, `www/series.js`, `tests/testthat/test-export.R`, the fixture bundle |
| the cache | `scripts/prerender.R redtide`: 0 months rendered and 502 up to date under `42c21f97` (2,515 files) and under `3d4bbc34` (1,507 files) |
| `data_accuracy_issue3.R` | 28 checks, none failed |
| headless Chrome 158, the four driver pages | the whole page (the two downloads of 2018 fetched, 93,739 and 412,893 bytes); the typed box (the overlay within 0.015 px of the image, the box within 0.012 px of its place, none of the 5,148 cell centers on the wrong side of the veil; 86,273 bytes fetched); the drawn box (231, 60 and 134 cells; 5,289 bytes fetched); the free region (step 6; 101,428 bytes fetched). Each run ends without a script error; one console line in the four runs, the browser's notice when the box's driver resizes the page |

The command line at the final code (`Rscript scripts/export.R redtide data ...`; the time is the writing of the download, and the start of R adds about 1 s; the files are under `hoard/checkpoint_G/`):

| arguments | the download | time | size |
|---|---|---|---|
| `201809` | the monthly table of one month and the grid cells, the whole domain | 0.3 s | 58 KB |
| `201801 201812` | the monthly table of 2018 | 0.3 s | 59 KB |
| `all` | the monthly table of the 502 months | 0.5 s | 86 KB |
| `201801 201812 --items monthly,values,samples,ascii,netcdf` | everything for 2018: 30 files, 412,893 bytes, the size fetched in the browser | 1.1 s | 403 KB |
| `all --items monthly,values,samples,ascii,netcdf` | everything of the whole record: 1,010 files | 21.1 s | 10,152 KB |
| `all --items values --no-zeros` | the cell values above zero of the whole record | 0.8 s | 546 KB |
| the items of the fourth row, `--region box:-83.5,-82,26.5,28` | everything for 2018 in the test box: 30 files, 86,273 bytes, the size fetched in the browser | 1.5 s | 84 KB |
| the items of the fifth row, the same box | 1,010 files | 4.9 s | 1,628 KB |
| the items of the fourth row, `--region cells:cells_of_the_box.csv` | everything for 2018 in the free region of the box's 324 cells: 31 files, 88,078 bytes | 0.7 s | 86 KB |
| the items of the fifth row, the same cells | 1,011 files | 5.1 s | 1,613 KB |

**The pictures of the page** were taken again on the final page, which shows the three choices of the region: `figures/data_page_*.png` (the whole domain, three sizes of the window), `figures/data_box_*.png` (the test box, four sizes) and, new, `figures/data_free_1500x1100.png` (a free region, the grid cells of the test box). No console line in those runs.

![The Data Export page opened on a free region, the 324 grid cells of the test box](figures/data_free_1500x1100.png)

**What stays open.**
- A choice of a region on the Dashboard: Holden's note at checkpoints D and F, a sub-issue to open after this one. The region's code does not belong to the page's form: `region_resolve()` and `region_message()` on the server; in the browser `www/region.js`, which draws into the overlay the server's message names, and `www/draw.js`, which finds a map by its wrapper (`.data-map` with `data-prefix`) and the page's inputs by that prefix.
- The parked notes of the plan (section 7): yearly and seasonal tables, a wide layout of the cell values, GeoTIFF, a polygon given by coordinates, a background process for long downloads, the downloads of the Ecospace layers.
- [#13](https://github.com/WFS-FEM/DataPortal/issues/13), the citation and the data license, before a public release: they reach every download through `ATTRIBUTION.md`. [#10](https://github.com/WFS-FEM/DataPortal/issues/10), the host: whether it carries `ncdf4`, without which the NetCDF file is not offered.

**Checkpoint G.** Put to Holden on 25 Nov 2026: the pull request, marked ready for review; who merges it and deletes the branch (a merge commit, not a squash).

**Checkpoint G (Holden, 25 Nov 2026), recorded at step 0 of #19**, since the merged branch could not carry it. His word: "Please merge and delete the branch, then draft the sub-issue." Pull request #18 was merged that day with a merge commit, `0c7e2b5`; the merged tree is the tree of the branch's last commit, `68caf07`, the docs commit of step 7; the branch was deleted on GitHub and here, and #3 closed with the merge. The choice of a region on the Dashboard, the first item of "What stays open", is issue [#19](https://github.com/WFS-FEM/DataPortal/issues/19), opened by Holden on 25 Nov 2026 as a sub-issue of this one; its folder is `docs/issue19_dashboard-region/`.
