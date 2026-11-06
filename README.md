# WFS-Portal

Interactive tool for users to visualize outputs and download them: the monthly red tide maps of the West Florida Shelf first ([WFS-FEM/RedTideMaps](https://github.com/WFS-FEM/RedTideMaps)), and later the Ecospace model outputs (species and fleet distributions) beside them. A Shiny application that reads data bundles the producing pipelines publish, fetched here at pinned commits, and is built so that a product is a bundle plus a product definition: the same modules draw any monthly layer on the same grid under one shared month control.

Status (November 2026): Part 1, the red tide visualization tool, is built ([#1](https://github.com/WFS-FEM/WFS-Portal/issues/1), pull request [#4](https://github.com/WFS-FEM/WFS-Portal/pull/4)); exports ([#2](https://github.com/WFS-FEM/WFS-Portal/issues/2)) and the data portal ([#3](https://github.com/WFS-FEM/WFS-Portal/issues/3)) follow. The plan and the design are in `docs/issue1_part1-visualization/`; the decisions behind the two-repository layout are in the RedTideMaps issue [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23) and its plan.

## Quick start

```
git clone https://github.com/WFS-FEM/WFS-Portal.git
cd WFS-Portal
Rscript scripts/check_packages.R                 # shiny, bslib, jsonlite (+ ragg, testthat, png, rsconnect optional)
Rscript scripts/fetch_bundle.R redtide_5min      # the red tide bundle from a local RedTideMaps clone (config/local.R) or from GitHub
Rscript scripts/prerender.R redtide              # every panel of every month as PNG under cache/ (about 6 minutes, 60 MB)
Rscript -e "shiny::runApp('.', launch.browser = TRUE)"
```

On Windows without `Rscript` on the PATH, use the full path, for example `"C:/Program Files/R/R-4.5.1/bin/x64/Rscript.exe"`. The app also starts without the pre-render (it renders a month's panels on first view, about 0.2 s each), so a missing cache slows the first look but never stops the app.

## The app

One screen, no scrolling: the month's map with its count box and color bar; the key information (clipping method, nearshore hull fill, maximum cell, the areas above 10k, 100k and 1M cells/L, the month's exposure rank in the record); the four neighboring months as thumbnails (a click jumps to one); the grid cells by class and by value; the FWC samples of the month with one legend; the record series of the chosen metric with the month marked. A tall window gets the arrangement of the approved dashboards, a wide screen a landscape one (the preset's `layout`).

The month control sits in the sidebar: the slider over the months with data (placeholder months after the last FWC sample date are not offered), year marks every five years, a year back, a month back, play and pause, a month forward, a year forward, the play speed, a jump to a year. Keys: the left and right arrows step a month, the down and up arrows a year, Home and End jump to the ends, Space plays and pauses. The series plot is a slider too: press or drag on it to pick a month. Hover over the map to read the cell under the pointer ("Red tide: 584,321 cells/L"; "Land / NA" on land and in the Atlantic-side box) and over the series to read the month and its value ("2005-08 | 86,800,000 cells/L").

Every panel is a pre-rendered PNG served from `cache/`; no R graphics run while you step or play. The browser preloads the months around the one shown. The footer and the About panel name the bundle commit, the build date, the FWC sample end date, the schema and the render key.

## Products and configuration

- `config/products.R` is the product registry: one `product_def()` per product (today `redtide`: the bundle `redtide_5min` of RedTideMaps, its one layer, its panels, its style file).
- A preset chooses the site: `config/redtide.R` (the default: the standalone "Red Tide Maps" app, one product, no product tabs) or `config/portal.R` (the integrated portal, every enabled product). `app.R` takes the environment variable `WFS_PORTAL_CONFIG` if set, else `config/active.R` if present (gitignored; copy `config/active.example.R`), else `config/redtide.R`. Site options: `play_interval_ms` and `speeds_ms` (the play speeds), `preload_all` (TRUE lets the browser fetch the whole record after three seconds of quiet, for local use), `layout` ("auto", "portrait" or "landscape").
- `config/local.R` (gitignored; copy `config/local.example.R`) names the local RedTideMaps clone the fetch script copies from, and optionally `deploy_cmd` for `scripts/update.R --deploy`. Without it the fetch downloads from GitHub.
- `config/style/redtide.json` is the one place where the look of the red tide product is adjusted (colors, sizes, labels, the bins of the value histogram, the legend positions); it is laid over the display facts the bundle carries. A change there (or of `PLOT_VERSION` in `R/style.R` after a change of the plot code) gives the cache a new key: run `scripts/prerender.R redtide --prune` to rebuild it and drop the old folder.

## Data flow

RedTideMaps writes `out/<res>min/bundle/` at the end of every pipeline run (its schema: `docs/issue23_portal-bundle/bundle-schema.md` there, copied into the bundle as `SCHEMA.md`). `scripts/fetch_bundle.R` copies that folder into `data/<bundle_id>/` at a pinned commit, verifies every file against the bundle's manifest (and, from a local clone, that the bundle describes the maps beside it), and records the commit in `data/<bundle_id>/FETCH.json`. `scripts/prerender.R` turns the bundle into the PNGs the app serves, under `cache/<bundle_id>/<key>/` (the key is a hash of the plot version, the style and the sizes, so the URLs are immutable and a restyle is a new folder); a year is re-rendered only when its content changed, so a monthly update renders the current year in seconds. The app reads the bundle and the cache and nothing else. The Atlantic-side box of the grid carries no data (RedTideMaps decision D19): the viewer draws it as water without values.

## Monthly update

1. In RedTideMaps: run the pipeline, commit the deliverables and the bundle together, push, note the commit.
2. Here: `Rscript scripts/update.R redtide_5min` (from the local clone; or `--github --commit <sha>`), which fetches, pre-renders what changed, runs the tests and prints the `data:` commit to make; then commit and push.
3. Deploy, by whatever the host needs (none chosen yet); `scripts/update.R --deploy` runs the `deploy_cmd` of `config/local.R` when one is set.

What stays manual today lives on the RedTideMaps side (new VIIRS tifs by hand, the MODIS refresh opt-in, the hull-flag review, the commits).

## Deployment

The folder is the app. No host is chosen yet; the dependencies are kept to `shiny` (which brings `bslib`, `htmltools` and `jsonlite`) so that shinyapps.io, Posit Connect, a Shiny Server or a shinylive export all remain possible. `rsconnect::writeManifest()` resolves the dependencies (run as a dry check at the end of Part 1; its `manifest.json` is gitignored until a host deploys from git). An upload-style deploy carries the `cache/` folder with the app; a git-backed one needs the pre-render to run on the host or the cache committed.

## Repository layout

```
app.R                     the Shiny entry point: the preset, the products, the cache check, shinyApp()
DESCRIPTION               the dependencies, for installers and hosts
config/                   products.R (the registry), redtide.R and portal.R (presets), *.example.R (local copies), style/
R/                        the fetch, the bundle reader, the product contract, the style, the geometry, the summary lines,
                          the plot functions (plot_*.R), the cache (cache.R), the app (app_ui.R, app_server.R, mod_*.R, about.R)
scripts/                  check_packages.R, fetch_bundle.R, prerender.R, render_dashboard.R, update.R
data/<bundle_id>/         the fetched bundles (tracked) with FETCH.json
cache/                    the pre-rendered PNGs (gitignored)
www/                      portal.css, panels.js (the image swaps), keys.js (the keyboard and the play button), series.js (the series as a slider),
                          hover.js (the tips on the map and the series), preload.js
tests/testthat/           the tests and the fixture bundle
docs/issue<N>_<slug>/     one folder per issue: the plan, the figures approved at the checkpoints, the checklist
```

## Adding a product

A product is a bundle on the schema (one grid, one or more layers, a per-month summary, optional point samples) plus a `product_def()` in `config/products.R` and a style file. The red tide bundle is the first instance; an Ecospace run would be one bundle with one layer per species or fleet, and `products_from_bundle()` turns its layers into products. The panels a product shows are named in its definition (`map`, `series`, `bands`, `dist`, `samples`, `thumbs`, `info`); the modules compose what is named.

## Tests

`Rscript -e 'testthat::test_dir("tests/testthat")'`: the bundle reader, the product contract, the style and the cache key, the summary lines, the plot functions, the pre-render cache and the map region of the hover, and the Shiny modules on a fixture bundle (387 assertions in November 2026), plus the manual checklist of `docs/issue1_part1-visualization/checklist.md` for the app in a browser.

## Data sources and attribution

See `ATTRIBUTION.md` (shown in the app and on every export).

## License and authors

MIT (see `LICENSE`). Holden Harris, David Chagaris; the maps by the RedTideMaps pipeline (Chagaris, Vilas, Harris).
