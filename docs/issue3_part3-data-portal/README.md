# Issue #3: the red tide data portal (Part 3 of the portal)

The data behind the maps as downloads, for a range of months and for the whole grid or a region: a monthly table, the cell values, the FWC samples, and the maps as ESRI ASCII grids and as one NetCDF file, from a Data page in the app and from `scripts/export.R`. Every download is one zip with a README and is checked against its region before it is delivered. Part 3 of the portal (RedTideMaps [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23)), after the viewer (#1) and the figure exports (#2, #15). Issue [#3](https://github.com/WFS-FEM/DataPortal/issues/3), branch `3-build-red-tide-data-export-portal`, pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18), November 2026. The plan, with Holden's decisions (P1 to P4) and the routine calls (P5 to P19), is `issue3-part3-data-portal-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table, a test or a script the repository runs.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| 0 | the branch (Holden's, created from the issue), the baseline, this folder with the plan, the draft pull request [#18](https://github.com/WFS-FEM/DataPortal/pull/18); two leftovers of the session of #11 (the dataset's test count in the root README, the ending of #11 in its folder) | the folder; the pull request | e380152 (docs), docs |
| 1 | the tables for the whole domain, without a page: the region, the monthly table, the cell values, the samples, the grid table, the README of a download and its check before delivery; `scripts/export.R <product> data` | A: the whole record and the year 2018 from the command line; the 37 columns and the README's text for Holden's wording; times and sizes; the whole-domain table equal to the bundle's summary; the cache untouched | |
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
| `figures/` | the samples and figures approved at the checkpoints |
| `hoard/` | local copies: the handoff note of the session of #11, the downloads of the checkpoints (gitignored) |

## Results

The sections are in the order of the work.

### Step 0: the baseline and the decisions (24 Nov 2026)

**The baseline.** In the renamed folder, `C:\Repos\WFS-FEM\DataPortal`, on `main` at `485db0a`, the commit the branch starts from: `testthat::test_dir("tests/testthat")`, 1,046 assertions, 0 failed, 0 skipped, in 21 s (490 in `test-export.R`); the dataset's suite from `datasets/redtide_reports/`, 337 assertions, 0 failed, in 4 s. The runs changed no file: `git status` showed Holden's two files only, and the newest files of `cache/` and `data/` predate the runs.

**Holden's decisions (24 Nov 2026).** A "Data" page in the navbar (P1). The monthly table carries the exposure and all four groups of metrics: the bloom extent, the mean and the maximum, the FWC samples in the region, the flags of how the map was made (P2). One row per month, no yearly or seasonal table (P3). The single-file grid format is NetCDF through ncdf4, optional, in place of the GeoTIFF the issue names (P4; he chose it on reading the first draft of the plan). The routine calls P5 to P19 are in the plan, section 3.
