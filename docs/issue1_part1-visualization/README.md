# Issue #1: the visualization tool (Part 1 of the portal)

The first product of the portal and the standalone "Red Tide Maps" application: the monthly red tide maps of [WFS-FEM/RedTideMaps](https://github.com/WFS-FEM/RedTideMaps) shown month by month with their summary metrics, from the data bundle that pipeline writes ([RedTideMaps#23](https://github.com/WFS-FEM/RedTideMaps/issues/23); schema 1.0). Issue [#1](https://github.com/WFS-FEM/WFS-Portal/issues/1), branch `1-part1-viz`, pull request [#4](https://github.com/WFS-FEM/WFS-Portal/pull/4), November 2026. The plan, with the design the two repositories share, is `issue1-part1-visualization-plan.md`.

The conventions of the RedTideMaps docs folders apply here: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table or a test the repository runs; no check script, because the tests live in `tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint | commits |
|---|---|---|---|
| P1 | the skeleton (README, LICENSE, ATTRIBUTION.md, DESCRIPTION, the ignore and attribute rules, the presets, the registry, the package check, the fetch script) and the fetched bundle | `data/redtide_5min/FETCH.json`; the fetch report (manifest verified, the ASCII md5 guard) | a941b72 docs, 639c511 feat, 1f8eaae data |
| P2 | the product contract (the bundle reader, the product object, the style, the geometry, the summary helpers), the registry, the style file, the fixture bundle and the first tests | the test output; the printed product; the 2018-09 summary row | 6179f78 feat, e90d1f2 test |
| P3 | the plot functions and the static dashboard PNGs, before any Shiny code | the PNGs for eight months under `figures/`, reviewed in four rounds and approved | 51ea985 feat, 39d7f7b docs; then c4f9757 feat, d0c3aa7 docs, ceb110b test (the approved look) |
| P4 | the pre-render cache | the timing and size report; sampled PNGs; a second run rendering nothing | 867095a feat, 57f0369 test |
| P5 | the app: the month control, the map, the thumbnails | Holden's local run (the first found the page empty, see the checklist) | d91d35f feat |
| P6 | the remaining panels, the About page, the module tests | the full layout; the checklist | accfa62 feat, 3b02f02 test; then 991da8d feat (one screen, the year steps and the play button, the series as a slider) |
| P7 | the presets, the README, the update script, an rsconnect manifest dry run (no deploy) | both titles; the manifest resolves; the checklist | 6aba2f7 feat (the burst bug of Holden's review), bd7e05e feat (update.R), 9decc29 docs, 4d7ae0a config |

## Files

| File | What |
|---|---|
| `issue1-part1-visualization-plan.md` | the plan as approved in RedTideMaps#23 (4 Nov 2026), with the design sections that concern the portal |
| `figures/` | the static dashboards of eight months (2018-09, 2018-11, 2012-02, 2005-10, 2022-12, 1990-09, 1985-01, 2026-10) in the approved look of step P3, 12 x 13.5 inches at 150 dpi, rendered by `scripts/render_dashboard.R` |
| `checklist.md` | the manual checklist of the app with its results (plan section 8.3) |
| `comments/` | drafts of the comments posted to #1 (gitignored) |

## Results

What was built, in the order of the steps, with the numbers the tests and the scripts report.

- **The product.** `make_product()` turns the bundle into the object every module reads: 5,148 cells by 504 months, 502 viewer months (1985-01 to 2026-10; the two placeholders after the last FWC sample date are kept in the bundle and not offered), the summary row of every month, 181,411 FWC samples, the palette of 402 colors over 403 finite breaks, the geometry of the map, the style laid over the bundle's facts, and a key (the first 8 hex characters of the md5 of the plot version, the style and the sizes) that names its cache. It builds in 0.44 s.
- **The look** (step P3 and the four review rounds). The map in the pipeline palette with the count box near the bottom-left corner and the color bar; the month alone as the title; the class histogram square beside a new value histogram (the positive cells in 100k bins on the linear 0 to 4M axis of the map, each bar in the map color of its bin, the cells above 4M in a bar at the right); the samples panel with larger translucent dots, thin borders, and one legend that is the count box and the class key together (the zero dot first); the key information reduced to what the count boxes do not show (clipping method, nearshore hull fill with the fit status, the hull footprint when flagged, the maximum cell, the areas above 10k, 100k and 1M in km2 and cells, the exposure rank); the series with an era legend, its metric as a bold title and the month line; four equal thumbnails captioned by slot; no frames; text sizes raised after the first dashboards read too small (a layout() of three or more rows had shrunk every text to two thirds). The eight dashboards under `figures/` show it.
- **The cache** (step P4). `scripts/prerender.R redtide` writes every panel of every viewer month (main, thumb, hist, dist, samples), the placeholder thumbnail, the four series images with their geometry and a manifest with a content digest per year: 2,515 files, 60 MB, about 330 s on this machine (the per-year lines of the log; one line of the full run also counted an interruption while the machine was away). A no-change run renders nothing; a monthly update re-renders one year in seconds. A missing panel renders lazily at first view.
- **The app** (steps P5 to P7). One screen in the dashboard's arrangement or, on a wide window, a landscape one (`layout` in the preset); the month control in the sidebar with the year marks, the year and month steps, play and pause, the speed, the jump to a year, the keyboard; the series plot as a slider; the About page with the attribution and the data provenance; the footer with the bundle commit, the build date, the FWC sample date, the schema and the render key. Every panel is a pre-rendered image; the browser preloads the months around the one shown. The regression numbers of 2018-09, 2018-11 and 1990-09 and the other checks are in `checklist.md`.
- **The tests.** `testthat::test_dir("tests/testthat")`: 265 assertions over eight files (the bundle reader, the product contract, the style and the key, the summary lines, the plot functions, the cache, the Shiny modules on the fixture bundle) pass.
- **Presets and deploy check** (step P7). The default preset reads "Red Tide Maps", `config/portal.R` reads "WFS Portal", both with one "Maps" tab and "About". `rsconnect::writeManifest()` resolves 50 packages over 2,691 files in 37 s (no deploy, D18). `scripts/update.R <bundle_id>` runs the monthly step of this repository end to end: fetch, pre-render what changed, tests, and prints the `data:` commit to make.

Not in Part 1, by the plan: a deploy (the host is undecided), the exports (#2), the data portal (#3), a client-side player (the server-side flush suffices locally; the escalation is written down in the plan's section 5.5), and the Ecospace products (the registry and the modules are ready for them).
