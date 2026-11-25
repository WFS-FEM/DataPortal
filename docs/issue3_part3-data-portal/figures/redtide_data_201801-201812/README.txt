Red Tide Maps: exported data

4 CSV files in one zip: the monthly table, the cell values, the samples and the grid cells of Jan
  2018 to Dec 2018, 3,782 grid cells in the whole domain
Exported 2026-11-24.

Region
As given: the whole domain.
The rule: every grid cell with data is included, and every sample of the bundle in these months.
As resolved: 3,782 grid cells with data, 287,210 km2, within the rectangle of whole cells from
  longitude -87.5 to -81 and latitude 25 to 30.5 (78 columns by 66 rows of the grid).
Not in the tables: 1,310 land cells and 56 water cells without data (the Atlantic-side box).
Samples: 9,025 in these months; 6,434 on a water cell with map values, 2,588 at coastal stations
  (cells the grid treats as land), 3 just outside the grid.

Months
January 2018 to December 2018, 12 months.

Files
  redtide_monthly_201801-201812.csv: one row per month, 12 rows
    The monthly table: the time series of the region. Each month's exposure (the sum of the cell
    values), mean and maximum; the cells above zero by class, and the cells and their area at or
    above each threshold; the samples taken there; how the map was made.
  redtide_values_201801-201812.csv: a row for every cell of the region in every month, 45,384 rows
    The cell values: the maps as a table. The value of each grid cell of the region in each month,
    in cells/L, with the cell's number and the longitude and latitude of its center.
  redtide_samples_201801-201812.csv: a row per sample, 9,025 rows
    The samples: observations, not map values. Each sample taken in the region in these months (FWC
    FWRI red tide samples), with its count in cells/L, its own longitude and latitude, and the grid
    cell it falls in with that cell's type (water, coastal or outside).
  redtide_grid.csv: a row per grid cell of the region, 3,782 rows
    The grid cells: the region as resolved. Each grid cell of the region that carries data: its
    number, row and column, the longitude and latitude of its center, its area, its depth and the
    nearshore flag. The other tables name a cell by this number.

Columns
  redtide_monthly_201801-201812.csv
    year_month: the month as YYYY-MM
    year: the year
    month: the month of the year in two digits, 01 to 12
    n_cells: the grid cells with data in the region, the same in every row
    km2_cells: their area in km2, the same in every row
    exposure: the sum of cells/L over the region's cells, not weighted by area
    mean: exposure divided by n_cells: the mean cells/L over the region's cells, zeros included
    max_cells: the highest cell value of the month in the region, cells/L; 0 when the map is zero
      there
    max_cell: the cell of that maximum (the first in cell order on a tie); NA when the map is zero
      there
    max_lon: the longitude of that cell's center; NA with max_cell
    max_lat: the latitude of that cell's center; NA with max_cell
    n_pos: the region's cells above zero
    n_le1k: the cells above zero in the class <= 1k cells/L; the classes are right-closed and sum
      to n_pos
    n_1k_10k: the cells above zero in the class 1k to 10k cells/L
    n_10k_100k: the cells above zero in the class 10k to 100k cells/L
    n_100k_1M: the cells above zero in the class 100k to 1M cells/L
    n_gt1M: the cells above zero in the class > 1M cells/L
    n_ge10k: the cells at or above 10k cells/L
    km2_ge10k: their area in km2
    n_ge100k: the cells at or above 100k cells/L
    km2_ge100k: their area in km2
    n_ge1M: the cells at or above 1M cells/L
    km2_ge1M: their area in km2
    n_samples: the samples taken in the region that month, zero counts included
    n_samples_water: those on a water cell with map values (cell_type water in the samples table)
    n_samples_pos: those with a count above zero
    s_le1k: the samples above zero in the class <= 1k cells/L; the classes sum to n_samples_pos
    s_1k_10k: the samples above zero in the class 1k to 10k cells/L
    s_10k_100k: the samples above zero in the class 10k to 100k cells/L
    s_100k_1M: the samples above zero in the class 100k to 1M cells/L
    s_gt1M: the samples above zero in the class > 1M cells/L
    s_max: the highest count among the month's samples in the region, cells/L; NA without a sample
    use: how the month's map was made, the same for every region: hybrid = VIIRS clip, hull
      footprint added inside the nearshore set; viirs = VIIRS clip; hybrid_modis = MODIS clip, hull
      footprint added inside the nearshore set; modis = MODIS clip; pred = hull-clipped prediction
      (no satellite coverage)
    fit_status: whether a model was fit that month: fitted = a model was fit; failed = the fit
      failed (all-zero layer); none = no fit attempted
    converged: whether the fit converged; NA when no model was fit
    viirs_status: the VIIRS satellite layer of the month: positive = VIIRS layer with detections;
      zero = VIIRS layer, no detection; missing = inside the VIIRS era, tif missing; no_coverage =
      outside the VIIRS era
    hull_flagged: the pipeline's flag on a month served by the sample hulls alone whose footprint
      spans more than the configured limit; NA for a month without samples
  redtide_values_201801-201812.csv
    year_month: the month as YYYY-MM
    year: the year
    month: the month of the year in two digits, 01 to 12
    cell: the number of the grid cell (the grid table lists the cells)
    lon: the longitude of the cell's center in decimal degrees east (west is negative)
    lat: the latitude of the cell's center in decimal degrees north
    value: the map's value in the cell that month, cells/L; 0 where the map is zero
  redtide_samples_201801-201812.csv
    year_month: the month as YYYY-MM
    year: the year
    month: the month of the year in two digits, 01 to 12
    cells: the sample's count, cells/L
    lon: the sample's longitude in decimal degrees east (west is negative)
    lat: the sample's latitude in decimal degrees north
    cell: the grid cell the sample falls in; NA just outside the grid
    cell_type: water = the sample's cell is a water cell of the grid and has map values; coastal =
      the grid treats the cell as land (shoreline, bay and estuary stations): no map value there,
      but the model uses the sample like any other; outside = just off the grid
  redtide_grid.csv
    cell: the number of the grid cell, counted row by row from the northwest corner
    row: its row, 1 at the north edge
    col: its column, 1 at the west edge
    lon: the longitude of the cell's center in decimal degrees east (west is negative)
    lat: the latitude of the cell's center in decimal degrees north
    km2: the cell's area in km2
    depth_m: its depth in meters
    nearshore: TRUE when the cell is in the nearshore set of the pipeline

Checks
Before the download was delivered, each file was read back and tested:
The table of the grid cells holds the region's 3,782 cells with data; each center lies in its own
  cell and in the region.
The cell values hold 45,384 rows: every cell of the region in each of the 12 months, each row with
  its cell's center and the product's value.
The monthly table: exposure and the cells above zero, recomputed month by month from the product,
  agree; the cell values written sum to it; for the whole domain its 26 shared columns equal the
  bundle's summary.
The samples table holds 9,025 rows: the bundle's samples of the region in these months, each in the
  region by its own coordinates.

Before you use the data
The maps are model products, not observations: the Attribution below names the method and its
  sources.
How a month's map was made differs from month to month (the columns use, fit_status and
  viirs_status of the monthly table), so months are not strictly comparable; a month without a
  fitted model is a map of zeros.
A zero is a cell the map leaves at zero that month. It is not a place sampled and found clean: the
  samples table holds what was sampled.
The column exposure is a sum over the region's cells and grows with the region: compare regions by
  mean or by the area columns.
Land and the water cells without data are in no table.
The samples are kept as the bundle delivers them, repeated rows and coastal stations included. A
  coastal station (cell_type coastal) lies in a cell the grid treats as land, so the maps have no
  value in its own cell.
The numbers are printed so that they read back exactly (15 significant digits, 17 where needed);
  the digits do not express precision.
In a spreadsheet, a year_month such as 2018-09 opens as a date (the year and month columns are
  there for that), and a table of more than 1,048,576 rows does not open whole.
The data change with each monthly run of the pipeline: cite the data line under Provenance.

Provenance
Chagaris, Harris, Vilas, Yao, Hu, et al., West Florida Shelf Fisheries Ecosystem Modeling (WFS-FEM)
  Project
Data: WFS-FEM/RedTideMaps @ 9d16411 | maps built 2026-11-20 | FWC FWRI red tide samples through
  2026-10-21 | NOAA satellite imagery | USF Optical Oceanography satellite processing and analysis
  | UF Fisheries Ecosystem Modeling Lab spatial analysis and map products
Supported by the NOAA RESTORE Science Program, NA23NOS4510303, Operationalizing the West Florida
  Shelf ecosystem model and application to red tides, stock assessment, and catch advice for Gulf
  of Mexico reef fish
Bundle redtide_5min, schema 1.1.

Attribution
The red tide maps are produced by the WFS-FEM/RedTideMaps (https://github.com/WFS-FEM/RedTideMaps)
pipeline (Chagaris, Vilas, Harris; MIT license) on the West Florida Shelf Ecospace grid (Vilas et
al. 2023 (https://www.nature.com/articles/s41598-023-29327-z)), as part of the project
"Operationalizing the West Florida Shelf ecosystem model and application to red tides, stock
assessment, and catch advice for Gulf of Mexico reef fish" (PI David Chagaris, University of
Florida). In situ Karenia brevis cell counts: Florida Fish and Wildlife Conservation Commission,
Fish and Wildlife Research Institute, Harmful Algal Bloom (HAB) Events layers of the FWC GIS Open
Data (ArcGIS REST services). Satellite bloom detection: University of South Florida Optical
Oceanography Laboratory (PI Chuanmin Hu), monthly VIIRS red tide probability maps (Hu et al. 2015;
Yao et al. 2023) and MODIS nFLH served by NOAA CoastWatch ERDDAP (Hu et al. 2005). Model: sdmTMB.
The maps are model products, not observations, and not an FWC or USF product; the RedTideMaps
README describes the method and its limits.

