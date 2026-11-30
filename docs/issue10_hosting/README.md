# Issue #10: hosting and deployment

Where the portal is hosted and how it is deployed: start on the Free plan of Posit Connect Cloud, built so the app can move without code changes, and move to a dedicated host (UF PubApps first) only when a stated trigger is met. Issue [#10](https://github.com/WFS-FEM/DataPortal/issues/10), branch `10-hosting-and-deployment`, November 2026. The plan, with the decisions, the options compared and the sources, is `issue10-hosting-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan and the checklist. One difference from #1 and #5: the prices and plan limits in the plan of 19 Nov were read from search-result summaries of the vendor pages, not from the pages opened in full. The plan's section 12 (30 Nov 2026) holds what the Posit Connect Cloud documentation itself says, and what is still open.

## Status (30 Nov 2026)

The decision is made and documented (19 Nov), and the issues it waited for are closed: #2 (exports), #11 (the repository name), #3 and #19. Steps 0 to 4 are on the branch. Nothing is deployed yet: there is no `deploy` branch, no content on the host and no landing page. Holden decided on 30 Nov that the first deploy is made that day (the plan's H7 to H10); the same day he made the repository public, created the Connect Cloud account and installed the Posit Connect Cloud app on WFS-FEM.

## Steps

| step | what | evidence | commits |
|---|---|---|---|
| H0 | the decision: options compared (Posit Connect Cloud, UF PubApps, Jetstream2, a cloud VM, NOAA Fisheries Connect, shinyapps.io, Shinylive, others), staged plan agreed | `issue10-hosting-plan.md`; first written in RedTideMaps `docs/hosting/` (commit `4ab757b`) | this folder |
| H2 | the repository name (#11) | `DataPortal`, decided 23 Nov 2026 and renamed on GitHub 24 Nov 2026; the app's public name "WFS-FEM Data Portal" (`docs/issue11_repository-name/`) | the branch of #11 |
| 0 | the state at the start: readiness, the Connect Cloud documentation read, the four decisions of 30 Nov, the baseline, the search of the history before the repository becomes public | "Step 0" below; the plan's section 12 | |
| 1 | the data-root setting, `WFS_PORTAL_DATA` | "Step 1" below; checklist item 11 | |
| 2 | the deployable folder (`scripts/build_deploy.R`) and the deploy workflow, its build half run on the pull request | "Steps 2 to 4" below: built and checked on the machine; the workflow not yet run | |
| 3 | the Dockerfile and its check in CI | "Steps 2 to 4" below: written; not yet built anywhere | |
| 4 | the landing page as a file, the Pages workflow, the opening sentence of `ATTRIBUTION.md` | "Steps 2 to 4" below: the page as a file; not published | |
| 5 | the first deploy: the repository public, the host connected, the `deploy` branch published, the landing page live | | |
| 6 | the measurements on the host (cold start, memory, the exports), and the update path | | |
| 7 | the READMEs, the checklist complete | | |

Steps 0 to 4 are sections A to C of the issue and make the first pull request; steps 5 to 7 are section D and make the second. A workflow started by hand runs only once its file is on `main`, so the first merges before the first deploy.

## Files

| file | what |
|---|---|
| `issue10-hosting-plan.md` | the plan agreed on 19 Nov 2026: the decisions H1 to H6, the stages, the deploy path, the portability pieces, the untested templates, the move triggers, the options, the sources; section 12, 30 Nov 2026: the decisions H7 to H10, what the Connect Cloud documentation says, what follows for the earlier sections, the order of the work |
| `checklist.md` | the verification items with their results |

## Results

### Step 0: the state at the start (30 Nov 2026)

**Readiness.** Checked before any change, on `main` at `d6deb1d` (the merge of pull request #20).

| what | state on 30 Nov 2026 |
|---|---|
| the remote | `origin` is `https://github.com/WFS-FEM/DataPortal.git`; the local `main` is the remote's; no pull request open |
| the branch | `10-hosting-and-deployment`, created by Holden from the issue at `d6deb1d` |
| the repository | private. The Free plan publishes from public repositories only (the plan's section 12), and GitHub Pages is not offered for it while it is private |
| the host | not connected: the Posit Connect Cloud GitHub App is not installed on WFS-FEM, and no Connect Cloud account is registered on the machine (rsconnect 1.8.0 knows a shinyapps.io account only) |
| the attribution (#13) | open; the wording goes live as provisional (H7) |
| Actions | enabled; the snapshot workflow's last five runs succeeded |
| the machine | R 4.5.1; shiny 1.12.0, bslib 0.9.0, jsonlite 2.0.0, zip 2.3.3, ragg 1.5.0, gifski 1.32.0-2, ncdf4 1.24; Docker not installed, so the image is tried in CI only |

**The decisions of 30 Nov** are H7 to H10 of the plan: the first deploy that day with the attribution provisional; the landing page at `https://wfs-fem.github.io/DataPortal/`; the preset `config/portal.R`, "WFS-FEM Data Portal"; the repository public just before the first deploy.

**The baseline**, on the untouched code.

| what | result |
|---|---|
| the suite | 3,590 assertions, 0 failed, 0 skipped, 107 s |
| the dataset's suite | 337 assertions, 0 failed, 0 skipped, 6 s |
| the cache | `scripts/prerender.R redtide`: 0 months rendered, 502 up to date under each key; `b2ab7733` 2,515 files and 61.0 MB, `589f2c2b` 1,507 files and 31.0 MB |
| the app's start | 3.6 to 3.9 s from starting R to the first answer on `/` (three runs under each preset; a page of 66,047 bytes under `config/portal.R`, 66,035 under `config/redtide.R`) |
| memory at rest | 185 to 187 MB working set, 212 to 213 MB private, 5 s after the start with no session open |

**The search of the history, before the repository becomes public** (H10). Every commit of every branch, 174 commits and 5,882 distinct paths.

- File names: none that names a key, a token, a password, a credential, an environment file, `config/local.R`, `config/active.R`, an `rsconnect/` record, an R history or workspace, or a `hoard/` folder. One path was ever deleted, the project file under its old name.
- Text of every commit: no key or token of the shapes GitHub, AWS, Google, Slack and OpenAI issue, no private key block, no password, secret, token or API key assigned to a quoted value, no path under a user's folder, no mention of a cloud drive. The machine paths that do appear are `C:/Repos/WFS-FEM`, `C:/Program Files/R` and `C:/Program Files/Google`.
- Addresses: the commits carry Holden's own address as author (165 commits) and the snapshot workflow's `noreply` address. The files hold no address outside `datasets/redtide_reports/raw/`, apart from that `noreply` address in the workflow file. The stored pages under `raw/` hold two, one at `myfwc.com` and one at `noaa.gov`, as the agencies' public pages print them.
- Not searched as text: the 69 PNGs, 4 PDFs and 2 GIFs, which are the app's screenshots and exported figures under the `figures/` folders of `docs/` and the dataset's `checks/`.
- What becomes public with the code: the record of every issue under `docs/`, with Holden's replies at the checkpoints as they are quoted there; and the 5,462 files of FWC's and NOAA's stored pages under `datasets/redtide_reports/raw/` (17.3 MB), which the dataset's README describes as a Florida public record and a work of the United States Government.

The search's own output is kept under `hoard/checkpoint_A/` (not tracked).

### Step 1: the data-root setting (30 Nov 2026)

One environment variable beside `WFS_PORTAL_CONFIG`: `WFS_PORTAL_DATA` names a folder that holds `data/`, `cache/` and the notes folders in the layout of the repository. Not set, the folder is the app's own and every path is what it was. The code, `config/`, `www/` and `ATTRIBUTION.md` stay in the app's folder either way.

**How it is built.** `data_root()` in `R/product.R` is the one function that reads the variable; `data_path()` beside it gives the app its paths (`data/<bundle_id>`, `cache`) unchanged when the variable is not set. `make_product()` takes the data root for the notes folder, and a product built on another folder carries it (`data_root`); `cache_dir()` in `R/cache.R` follows the product's folder whatever root a module passes, so no module changed. `app.R` reads the bundle and serves `cache/` through `data_path()`. The scripts that read the bundle (`scripts/prerender.R`, `scripts/export.R`, `scripts/render_dashboard.R`) and the fetch (`R/fetch.R`) use the same folder, so a fetch and a pre-render run with the variable set fill it. `scripts/update.R` says so when the bundle lands outside the repository, and that the notes folder, which the dataset's scripts build in the repository, is to be copied there. The tests unset the variable at their start (`tests/testthat/helper-source.R`).

**Checks.**

| what | result |
|---|---|
| the suite | 3,638 assertions, 0 failed, 0 skipped, 96 s: the 3,590 of before and 48 in the new `tests/testthat/test-data-root.R` |
| the whole domain | the stored message log of #19 is reproduced (`test-domain-baseline.R`, its 24 assertions) |
| the pre-render script with the variable set | in the suite: the bundle copied to another folder, the script stops for the notes folder until it is there too, then writes the cache there; the repository's own cache is not touched |
| the fetch with the variable set | `scripts/fetch_bundle.R redtide_5min` into an empty folder: 94 files and `FETCH.json` there, manifest verified; `git status` of the repository the same before and after |
| the app with its data outside its folder | run from a folder that holds the code alone (`app.R`, `R/`, `config/`, `www/`, `DESCRIPTION`, `ATTRIBUTION.md`; 0.6 MB) with `WFS_PORTAL_DATA` naming a second folder (the bundle, the cache and the notes folder; 4,134 files), under `config/portal.R`, headless Chrome 158 |
| the Dashboard there, window 1500 by 1100 | every picture loaded (the map, the two histograms, the samples, the four thumbnails, the series), the key information and the red tide reports filled; the 32 lines of the page's geometry are those of the whole domain at checkpoint E of #19, line for line; no console message |
| the Data Export page there | the driver of #3, 23 lines as before: the summaries, the two refusals, and two downloads fetched, the monthly table with the NetCDF file (93,740 bytes) and everything for 2018 (412,894 bytes), each a zip; no console message |

A first run of the browser check printed three console lines ("An unknown error occurred when fetching the script"). They came from the browser, not the app: the folder of the browser's profile had a path too long for Chrome to create its own folders in. With a shorter path the same check prints none.

### Steps 2 to 4: the deployable folder, the workflows, the Dockerfile, the landing page (30 Nov 2026)

**What does not work yet.** Nothing here has run on GitHub: the two workflows and the Dockerfile are written and are first tried when the branch is pushed and the pull request opened. Docker is not installed on the machine, so the image has not been built at all. The landing page is a file; its link to the app holds a placeholder until the app has an address (step 5).

**The deployable folder.** `scripts/build_deploy.R <out_dir>` builds, outside the repository, the folder a host runs: `app.R`, `R/`, `config/`, `www/`, `DESCRIPTION`, `ATTRIBUTION.md`, `LICENSE`; the bundle and the notes folder of every product the preset enables; the cache folders of their current keys, after `scripts/prerender.R` has brought them up to date, and only when every panel of every month is there; `config/active.R`, which names the preset (`config/portal.R` unless `--preset` says otherwise), so the host needs no setting; `DEPLOY.json` (the commit, the preset, the bundles with their commits, the cache keys); and `manifest.json` from `rsconnect::writeManifest()`. It stops when the manifest lacks one of shiny, bslib, jsonlite, zip, ragg, gifski and ncdf4, when the folder holds anything of `raw/`, `checks/`, `docs/`, `tests/`, `hoard/` or `scripts/`, and when the manifest and the folder do not list the same files.

On the machine, 30 Nov 2026, from the working tree at `d6deb1d` with this branch's changes:

| entry | files | MB |
|---|---|---|
| `cache/` | 4,029 | 92.39 |
| `data/` | 95 | 9.49 |
| `datasets/` (the notes folder) | 10 | 4.07 |
| `R/` | 37 | 0.35 |
| `www/` | 10 | 0.07 |
| `config/` | 7 | 0.01 |
| `manifest.json` | 1 | 0.56 |
| `app.R`, `DESCRIPTION`, `ATTRIBUTION.md`, `LICENSE`, `DEPLOY.json` | 5 | under 0.01 |
| total | 4,194 | 106.93 |

Built in 41 s with the pre-render finding all 502 months up to date, in 20 s without it. The manifest names 38 packages for R 4.5.1, the seven among them, and none of testthat, png, pdftools, rsconnect and renv.

**Two faults the first trial showed, both mended in the script.**

- The bundle's own manifest lists its `.gitattributes`; the copy left out files whose names begin with a dot, and the app, started from the folder, stopped with "The bundle at data/redtide_5min does not match its manifest (0 mismatched, 1 missing, 0 extra)". The copy now takes every file, and the test reads the bundle back from the built folder.
- `rsconnect::writeManifest()` listed a `.Rbuildignore` that is not in the folder: it lists the files of its own temporary copy, where renv writes that file because the folder has a `DESCRIPTION`. A host that deploys from git takes the files the manifest lists, so the entry is taken out, and the manifest written again is compared with rsconnect's: the same in everything else.

**Checks on the machine.**

| what | result |
|---|---|
| the suite | 3,687 assertions, 0 failed, 0 skipped, 73 s: 49 in the new `tests/testthat/test-build-deploy.R` (the folder built without the pre-render and the manifest and read back; the refusals of a folder inside the repository, a folder that is not empty and a preset that is not one) |
| the app from the built folder, no setting given | headless Chrome 158, window 1500 by 1100: the title "WFS-FEM Data Portal"; the 32 lines of the Dashboard's geometry those of the whole domain in #19, line for line; no console message |
| `scripts/check_runtime.R` on the built folder | the five panels of October 2026 drawn at run time are the cached files, byte for byte; a map as PNG, TIFF and JPG, a dashboard, the PDF pages of 2026, a GIF of three months and a data download with the NetCDF file are each written (0.1 to 0.6 s each); the font is Arial; ragg 1.5.0, gifski 1.32.0-2, ncdf4 1.24 |

**The deploy workflow**, `.github/workflows/deploy.yaml`, three jobs. `build`: R 4.5.1, the four imports and ragg, gifski, ncdf4 and rsconnect; the font the pictures are drawn in; the script; the app started from the built folder (the page's title, a cached map served and compared with the file); `scripts/check_runtime.R` on the runner; the folder kept as an artifact for 7 days. `docker`: the image built from that folder, the same three looks through the container's port, and `scripts/check_runtime.R` inside it. `publish`: only when the workflow is started by hand on `main`; the folder pushed as the single commit of `deploy`. On a pull request that touches the app or the build, the first two jobs run and nothing is published.

**The Dockerfile**: `rocker/r-ver:4.5.1`, the seven packages installed by pak with their system libraries, the DejaVu and Liberation fonts, a user of its own, port 3838; built from the deployable folder, so the image carries the cache and the preset.

**The landing page**, `landing/index.html` (the plan said `site/`; that name is the built folder's in the workflow): one static page with no outside file: the name, what the portal shows and exports, the link to the app (one place, `id="app-link"`), the request to link to this page, the short attribution with "provisional", the two repositories, the authors' and the funding lines. `.github/workflows/pages.yaml` publishes the folder on a push to `main` that touches it; its jobs are skipped while the repository is private, and while the link still holds the placeholder the run says so and publishes nothing (it does not fail, so that the merge of the first pull request, with the repository public by then, leaves no failed run on `main`). `.gitignore` excepts `landing/*.html` from its `*.html`.

**`ATTRIBUTION.md`**: the opening sentence now says the providers' wording is provisional and names #13. The paragraphs the app shows are unchanged.

**Checkpoints A to D (30 Nov 2026)** were put to Holden together, with what did not work yet first (the workflows and the Dockerfile never run, the landing page a file, the host not connected), the search of the history, and three things told: one identical one-line substitution made with `sed -i` in three tracked scripts in the place of the Edit tool (the diffs are that line; not to be repeated), the folder `landing/` in the place of `site/`, and the local RedTideMaps clone being ahead of the fetched bundle. His reply: "1) Please commit and push. Open a draft PR please. 2) I created a Posit Connect Cloud account, and have also set the repo settings for WFS-FEM/DataPortal to now be public, 3) Please keep "provisional"". Point 3 answered whether the app itself should show the word; read here as: the word stays where it is, in `ATTRIBUTION.md` and on the landing page, and the app's text is not changed (the reading is Claude's). Seen on GitHub after his reply: the repository is public, and the app `posit-connect-cloud` is installed on WFS-FEM for selected repositories. So the repository became public before the first pull request merged, earlier than the order of step 5; the Pages workflow was changed for that (above).
