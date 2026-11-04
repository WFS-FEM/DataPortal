# Issue #1: the visualization tool (Part 1 of the portal)

The first product of the portal and the standalone "Red Tide Maps" application: the monthly red tide maps of [WFS-FEM/RedTideMaps](https://github.com/WFS-FEM/RedTideMaps) shown month by month with their summary metrics, from the data bundle that pipeline writes ([RedTideMaps#23](https://github.com/WFS-FEM/RedTideMaps/issues/23); schema 1.0). Issue [#1](https://github.com/WFS-FEM/WFS-Portal/issues/1), branch `1-part1-viz`, November 2026. The plan, with the design the two repositories share, is `issue1-part1-visualization-plan.md`.

The conventions of the RedTideMaps docs folders apply here: one folder per issue with the plan, the figures approved at the checkpoints and the checklist; every number in this README comes from a table or a test the repository runs; no check script, because the tests live in `tests/testthat/`.

## Steps

| step | what | evidence at the checkpoint |
|---|---|---|
| P1 | the skeleton (README, LICENSE, ATTRIBUTION.md, DESCRIPTION, the ignore and attribute rules, the presets, the registry, the package check, the fetch script) and the fetched bundle | `data/redtide_5min/FETCH.json`; the fetch report (manifest verified, the ASCII md5 guard) |
| P2 | the product contract (the bundle reader, the product object, the style, the geometry, the summary helpers), the registry, the style file, the fixture bundle and the first tests | the test output; the printed product; the 2018-09 summary row |
| P3 | the plot functions and the static dashboard PNGs, before any Shiny code | the PNGs for eight months under `figures/`, approved |
| P4 | the pre-render cache | the timing and size report; sampled PNGs; a second run rendering nothing |
| P5 | the app: the map and the month control | scrolling and play, locally |
| P6 | the remaining panels | the full layout; the checklist |
| P7 | the presets, the README, an rsconnect manifest dry run (no deploy) | both titles; the manifest resolves |

## Files

| File | What |
|---|---|
| `issue1-part1-visualization-plan.md` | the plan as approved in RedTideMaps#23 (4 Nov 2026), with the design sections that concern the portal |
| `figures/` | the static dashboard PNGs of step P3 (approved at checkpoint I) |
| `checklist.md` | the manual checklist of the app with its results (step P6) |
| `comments/` | drafts of the comments posted to #1 (gitignored) |

## Results

(Filled in at the checkpoints.)
