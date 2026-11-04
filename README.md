# WFS-Portal

Interactive tool for users to visualize outputs and download them: the monthly red tide maps of the West Florida Shelf first ([WFS-FEM/RedTideMaps](https://github.com/WFS-FEM/RedTideMaps)), and later the Ecospace model outputs (species and fleet distributions) beside them. A Shiny application that reads data bundles the producing pipelines publish, fetched here at pinned commits, and is built so that a product is a bundle plus a product definition: the same modules draw any monthly layer on the same grid under one shared month control.

Status (November 2026): Part 1, the red tide visualization tool, is being built ([#1](https://github.com/WFS-FEM/WFS-Portal/issues/1)); exports ([#2](https://github.com/WFS-FEM/WFS-Portal/issues/2)) and the data portal ([#3](https://github.com/WFS-FEM/WFS-Portal/issues/3)) follow. The plan and the design are in `docs/issue1_part1-visualization/`; the decisions behind the two-repository layout are in the RedTideMaps issue [#23](https://github.com/WFS-FEM/RedTideMaps/issues/23) and its plan.

## Quick start

```
git clone https://github.com/WFS-FEM/WFS-Portal.git
cd WFS-Portal
Rscript scripts/check_packages.R                 # shiny, bslib, jsonlite (+ ragg, testthat, png, rsconnect optional)
Rscript scripts/fetch_bundle.R redtide_5min      # the red tide bundle from a local RedTideMaps clone (config/local.R) or from GitHub
# the pre-render and the app itself arrive with steps P4 and P5 of Part 1
```

On Windows without `Rscript` on the PATH, use the full path, for example `"C:/Program Files/R/R-4.5.1/bin/x64/Rscript.exe"`.

## Products and configuration

- `config/products.R` is the product registry: one `product_def()` per product (today `redtide`: the bundle `redtide_5min` of RedTideMaps, its one layer, its panels, its style file).
- A preset chooses the site: `config/redtide.R` (the default: the standalone "Red Tide Maps" app, one product, no product tabs) or `config/portal.R` (the integrated portal, every enabled product). `app.R` takes the environment variable `WFS_PORTAL_CONFIG` if set, else `config/active.R` if present (gitignored; copy `config/active.example.R`), else `config/redtide.R`.
- `config/local.R` (gitignored; copy `config/local.example.R`) names the local RedTideMaps clone the fetch script copies from. Without it the fetch downloads from GitHub.
- `config/style/redtide.json` is the one place where the look of the red tide product is adjusted (sizes, colors, labels); it is laid over the display facts the bundle carries.

## Data flow

RedTideMaps writes `out/<res>min/bundle/` at the end of every pipeline run (its schema: `docs/issue23_portal-bundle/bundle-schema.md` there, copied into the bundle as `SCHEMA.md`). `scripts/fetch_bundle.R` copies that folder into `data/<bundle_id>/` at a pinned commit, verifies every file against the bundle's manifest (and, from a local clone, that the bundle describes the maps beside it), and records the commit in `data/<bundle_id>/FETCH.json`. The pre-render step turns the bundle into the PNGs the app serves; the app reads the bundle and the cache and nothing else. The Atlantic-side box of the grid carries no data (RedTideMaps decision D19): the viewer draws it as water without values.

## Monthly update

1. In RedTideMaps: run the pipeline, commit the deliverables and the bundle together, push, note the commit.
2. Here: `Rscript scripts/fetch_bundle.R redtide_5min` (from the local clone, or `--github --commit <sha>`), then the pre-render, the tests, and a `data:` commit.
3. Deploy, by whatever the host needs (none chosen yet).

What stays manual today lives on the RedTideMaps side (new VIIRS tifs by hand, the MODIS refresh opt-in, the hull-flag review, the commits); a wrapper for step 2 is planned once Part 1 is done.

## Deployment

The folder is the app. No host is chosen yet; the dependencies are kept to `shiny` (which brings `bslib`, `htmltools` and `jsonlite`) so that shinyapps.io, Posit Connect, a Shiny Server or a shinylive export all remain possible. `rsconnect::writeManifest()` is run as a dry check at the end of Part 1.

## Repository layout

```
app.R                     the Shiny entry point (step P5)
DESCRIPTION               the dependencies, for installers and hosts
config/                   products.R (the registry), redtide.R and portal.R (presets), *.example.R (local copies), style/
R/                        the code: the fetch, the product contract, the bundle reader, the plotting functions, the cache, the modules
scripts/                  check_packages.R, fetch_bundle.R, prerender.R (P4), render_dashboard.R (P3)
data/<bundle_id>/         the fetched bundles (tracked) with FETCH.json
cache/                    the pre-rendered PNGs (gitignored)
www/                      the small JavaScript and CSS of the app
tests/testthat/           the tests and the fixture bundle
docs/issue<N>_<slug>/     one folder per issue: the plan, the figures approved at the checkpoints, the checklist
```

## Adding a product

A product is a bundle on the schema (one grid, one or more layers, a per-month summary, optional point samples) plus a `product_def()` in `config/products.R` and a style file. The red tide bundle is the first instance; an Ecospace run would be one bundle with one layer per species or fleet, and `products_from_bundle()` turns its layers into products.

## Tests

`Rscript -e 'testthat::test_dir("tests/testthat")'` (from step P2), plus the manual checklist of `docs/issue1_part1-visualization/checklist.md` for the app.

## Data sources and attribution

See `ATTRIBUTION.md` (shown in the app and on every export).

## License and authors

MIT (see `LICENSE`). Holden Harris, David Chagaris; the maps by the RedTideMaps pipeline (Chagaris, Vilas, Harris).
