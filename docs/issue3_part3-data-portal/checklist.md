# Issue #3 checklist: the red tide data portal

The verification of the plan (`issue3-part3-data-portal-plan.md`, section 6), filled in as the steps complete. "checked" names the evidence (a test count, a command, a file under `figures/`, a headless Chrome page); the items that need a hand on the mouse are Holden's and say so.

| # | item | result |
|---|---|---|
| 1 | The tests pass (`Rscript -e 'testthat::test_dir("tests/testthat")'`; 1,046 assertions before this issue; 337 in the dataset's suite) | step 0, 24 Nov 2026, in the renamed folder at `485db0a`, the commit the branch starts from: 1,046, 0 failed, 0 skipped (21 s); the dataset's suite: 337, 0 failed (4 s) |
| 2 | The monthly table has the same 37 columns for every region; for the whole domain 26 of them equal the bundle's summary over the 502 months | |
| 3 | Every table leads with `year_month` (YYYY-MM), `year` and `month` (MM); CSV without quotes, LF, `NA` for missing; the numbers by the bundle's rule | |
| 4 | The cell values list every data cell of the region in every month, zeros included, and without the zeros when asked; a table over the row limit is refused with its reason | |
| 5 | The samples of a download are the bundle's rows in the region | |
| 6 | A download is one zip with the files asked for, the grid table and `README.txt`; the README defines every column and prints the provenance and the attribution | |
| 7 | Every download is read back and checked before it is delivered; a failed check delivers nothing (the tamper tests) | |
| 8 | ESRI ASCII grids: the header, the crop to the region's window, NODATA on land, in the Atlantic-side box and outside the region; read back in base R | |
| 9 | The NetCDF file: time, lat and lon, the values as doubles identical to the product's, the attributes; read back through ncdf4; offered only where ncdf4 is installed | |
| 10 | A box by coordinates: a cell by its center, the edges included; a sample by its own position; every refusal with its reason | |
| 11 | The data of a box lie within the box: edges on cell centers, boxes smaller than a cell, on land, in the Atlantic-side box and partly outside the grid; seeded random boxes against a plain loop; a box and the rest of the domain sum to the whole | |
| 12 | The real test box (longitude -83.5 to -82, latitude 26.5 to 28): 231 data cells, 324 window cells, 115,918 samples; a figure drawn from the download itself | |
| 13 | The command line makes every data download (`scripts/export.R <product> data ...`), and its files equal the browser's (md5, the README's date line aside) | |
| 14 | The Data page: the choices, "All months available", the summary line, the download under its name (`shiny::testServer` and headless Chrome) | |
| 15 | The page's state lives in the browser's inputs: no `update*Input` in `R/mod_data.R` and `R/mod_region.R` | |
| 16 | The overlay shows the box as typed and the outline of its cells, aligned with the map at three window sizes (headless Chrome) | |
| 17 | A drawn box sets the four coordinates at its release, snapped to cell edges (headless Chrome, synthetic pointer events) | |
| 18 | A free region is a set of cells sent once per stroke; its download holds exactly those cells | |
| 19 | The Export dialog is unchanged: `test-export.R` not edited and green (490 assertions) | |
| 20 | The cache is untouched: the keys `42c21f97` and `3d4bbc34`, 0 months rendered and 502 up to date in each palette | |
| 21 | The page works with a real mouse and with touch; the downloads arrive and open (the tables in a spreadsheet, the NetCDF file in Holden's tools, one ASCII grid in a GIS) | Holden's |
