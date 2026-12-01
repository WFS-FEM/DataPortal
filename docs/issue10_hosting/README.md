# Issue #10: hosting and deployment

Where the portal is hosted and how it is deployed: start on the Free plan of Posit Connect Cloud, built so the app can move without code changes, and move to a dedicated host (UF PubApps first) only when a stated trigger is met. Issue [#10](https://github.com/WFS-FEM/DataPortal/issues/10), branch `10-hosting-and-deployment`, November 2026. The plan, with the decisions, the options compared and the sources, is `issue10-hosting-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan and the checklist. One difference from #1 and #5: the prices and plan limits in the plan of 19 Nov were read from search-result summaries of the vendor pages, not from the pages opened in full. The plan's section 12 (30 Nov 2026) holds what the Posit Connect Cloud documentation itself says, and what is still open.

## Status (1 Dec 2026)

The portal is public: the landing page is <https://wfs-fem.github.io/DataPortal/> and the app runs on Posit Connect Cloud, Free plan, from the branch `deploy` (steps 5 to 7 below). What stays open is Holden's: the attribution wording (#13), the HiPerGator question, and the first update from the pipeline to the site, which he moved to #24. The paragraph below is the status of 30 Nov 2026, at the start of the build.

The decision is made and documented (19 Nov), and the issues it waited for are closed: #2 (exports), #11 (the repository name), #3 and #19. Steps 0 to 4 are on the branch. Nothing is deployed yet: there is no `deploy` branch, no content on the host and no landing page. Holden decided on 30 Nov that the first deploy is made that day (the plan's H7 to H10); the same day he made the repository public, created the Connect Cloud account and installed the Posit Connect Cloud app on WFS-FEM.

## Steps

| step | what | evidence | commits |
|---|---|---|---|
| H0 | the decision: options compared (Posit Connect Cloud, UF PubApps, Jetstream2, a cloud VM, NOAA Fisheries Connect, shinyapps.io, Shinylive, others), staged plan agreed | `issue10-hosting-plan.md`; first written in RedTideMaps `docs/hosting/` (commit `4ab757b`) | this folder |
| H2 | the repository name (#11) | `DataPortal`, decided 23 Nov 2026 and renamed on GitHub 24 Nov 2026; the app's public name "WFS-FEM Data Portal" (`docs/issue11_repository-name/`) | the branch of #11 |
| 0 | the state at the start: readiness, the Connect Cloud documentation read, the four decisions of 30 Nov, the baseline, the search of the history before the repository becomes public | "Step 0" below; the plan's section 12 | `bd4dc49` |
| 1 | the data-root setting, `WFS_PORTAL_DATA` | "Step 1" below; checklist item 11 | `afadd47`, `a9dd414`, `3936aea` |
| 2 | the deployable folder (`scripts/build_deploy.R`) and the deploy workflow, its build half run on the pull request | "Steps 2 to 4" below: built and checked on the machine, and on GitHub in the `build` job (run 46490474032); the `publish` job not yet run; checklist items 8 and 9 | `1847d42`, `b363fab`, `acb5032`, `bd18c2e` |
| 3 | the Dockerfile and its check in CI | "Steps 2 to 4" below: the image built and checked in the `docker` job (the same run); checklist item 10 | `ea58b91`, `14b9811` |
| 4 | the landing page as a file, the Pages workflow, the opening sentence of `ATTRIBUTION.md` | "Steps 2 to 4" below: the page as a file; not published | `593b311`, `6066fda` |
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

**On GitHub: the deploy workflow's first runs (30 Nov 2026, pull request [#21](https://github.com/WFS-FEM/DataPortal/pull/21)).**

*What does not work yet.* The `publish` job has never run: it runs only when the workflow is started by hand on `main`, so there is no `deploy` branch (step 5). The Pages workflow has never run. Nothing is on the host.

Four runs; the first three each showed a fault, and each is mended in the workflow.

| run | at | what it showed |
|---|---|---|
| [46487117280](https://github.com/WFS-FEM/DataPortal/actions/runs/46487117280) | `6066fda` | `build` failed where the manifest is written: "required package(s) not installed: cpp11". systemfonts and textshaping (under ragg) name cpp11 in LinkingTo, the runner's binary install leaves such a package out, and the manifest's snapshot (renv) refuses. Mended: cpp11 among the workflow's packages (`acb5032`). The machine has cpp11 installed, so it did not show there |
| [46487944845](https://github.com/WFS-FEM/DataPortal/actions/runs/46487944845) | `acb5032` | `build` passed. `docker`: the image built for the first time; the check's first request failed ("Recv failure: Connection reset by peer") and the step ended before it printed the container's log. Supposed then: the app slow to listen. Mended: every error tried again for a minute, and the log printed by a step that always runs (`14b9811`) |
| [46489069932](https://github.com/WFS-FEM/DataPortal/actions/runs/46489069932) | `14b9811` | `docker` failed again, and the log said why: the app had stopped at its start, "The bundle at data/redtide_5min does not match its manifest (0 mismatched, 1 missing, 0 extra)". The artifact that carries the folder from `build` to the other jobs leaves out files whose names begin with a dot, so the bundle's `.gitattributes` did not arrive: the fault of the script's first trial, one stage later, and the supposition of the run before was wrong. The `publish` job reads the same artifact, so the `deploy` branch would have held a bundle the app refuses. Mended: the upload takes hidden files, and `docker` and `publish` begin with "The folder arrived whole", which stops unless the files present are exactly those `manifest.json` lists (`bd18c2e`) |
| [46490474032](https://github.com/WFS-FEM/DataPortal/actions/runs/46490474032) | `bd18c2e` | `build` passed (3 min 24 s) and `docker` passed (65 s); `publish` skipped, as on every pull request |

What the last run shows:

| what | result |
|---|---|
| the pre-render on the runner | 502 months drawn for each palette, none up to date (the runner starts with no cache): 61 s and 38 s. The cache of the earlier deploy does not need to be restored first (the plan's step 2 had that in reserve) |
| the folder built on the runner | 4,194 files, 106.71 MB, the cache 92.16 MB of it (on the machine 106.93 and 92.39; the pictures there are drawn in another font, below); the same two cache keys; built in 107 s with the pre-render. `DEPLOY.json` names the commit the run checked out, which on a pull request is GitHub's merge of the branch into `main` (`3895cca`), not a commit of the branch |
| the manifest written in CI | R 4.5.1, 39 packages: the machine's 38 and cpp11; shiny, bslib, jsonlite, zip, ragg, gifski and ncdf4 among them, none of testthat, png, pdftools, rsconnect and renv; 4,193 files listed, and the folder that reached the other job is those files and the manifest |
| the app from the folder, on the runner | the page titled "WFS-FEM Data Portal"; the map of October 2026 served from the cache, 43,836 bytes, the folder's file byte for byte |
| `scripts/check_runtime.R` on the runner | the five panels of October 2026 drawn at run time are the cached files, byte for byte; every export kind and the data download with the NetCDF file written; ragg 1.5.2; the app's folder can be written to |
| the image | built from the folder; pak installed the seven packages with their system libraries (ragg 1.5.0, from the image's own package snapshot) |
| the app in the container | answers on port 3838 with the same title; the same map served, byte for byte |
| `scripts/check_runtime.R` in the container | the five panels are the cached files, byte for byte, with ragg 1.5.0 against the 1.5.2 that drew the cache; every export kind and the data download written. The top of the app's folder cannot be written to by the app's user in the image (the script tests that folder only, not `cache/` under it); nothing needs to be written there, the cache being whole and the region's pictures going under the temporary folder |
| the font | the runner and the image both draw "sans" as DejaVu Sans Book; the machine draws it as Arial. So the cache a deploy carries is drawn in DejaVu Sans, not in the font of the pictures seen on the machine so far, and whether the host draws a region's panels in the same font at run time is to be seen at step 6 |

The logs of the four runs are under `hoard/checkpoint_C/ci/`.

**The merge of the first pull request.** #21 was marked ready with its checks green at the head (`a1b5e0d`, run 46491708071) and Holden merged it on 30 Nov 2026 with a merge commit, `5c3594e`; the merged tree is the branch head's. The Pages workflow ran on that push and published nothing, saying that the link still holds the placeholder (run 46504602261: the job `address` passed, `publish` skipped).

### Step 5: the first deploy (30 Nov 2026)

**The `deploy` branch.** On Holden's word ("Please start the deploy workflow") the deploy workflow was started by hand on `main` (`gh workflow run deploy.yaml --ref main`), run [46505240773](https://github.com/WFS-FEM/DataPortal/actions/runs/46505240773): `build`, `docker` and, for the first time, `publish` passed.

| what | result |
|---|---|
| the folder built from `main` at `5c3594e` | 4,194 files, 106.71 MB, built in 82 s (the pre-render of 502 months 46 s and 30 s for the two palettes); the manifest R 4.5.1 and 39 packages; the panels drawn at run time the cached files, byte for byte, on the runner and in the container |
| the branch `deploy` | one commit with no parent, `ac92ad2`, by github-actions[bot]: "deploy: 2026-11-30, built from 5c3594e of main (scripts/build_deploy.R; see DEPLOY.json)" |
| its files, read from GitHub | 4,194: `cache/` 4,029, `data/` 95, `datasets/` 10 (the notes folder), `R/` 37, `www/` 10, `config/` 7, and `app.R`, `DESCRIPTION`, `ATTRIBUTION.md`, `LICENSE`, `DEPLOY.json`, `manifest.json`; 106.71 MB; no `raw`, `checks`, `docs`, `tests`, `hoard`, `scripts` or `.github` anywhere in a path; the bundle's `.gitattributes` there |
| against `main`, blob for blob | each of the 162 files that `main` also has is the same blob on both; the others are the cache, `config/active.R` (which names `config/portal.R`), `DEPLOY.json` and `manifest.json` |
| `main` | still `5c3594e`: no cache and no manifest gained |

**The first publish on Connect Cloud failed, at the packages.** Holden published from GitHub (`WFS-FEM/DataPortal`, branch `deploy`, `app.R`) at 16:15 EST. The log he sent: the branch read at `ac92ad2`; "Connect Cloud is providing the following 36 R packages" (among them shiny 1.15.0, bslib 0.12.0, systemfonts 1.3.4, textshaping 1.1.0, cpp11 0.5.5, zip 3.0.2); "3 additional packages will be installed from the Internet"; and, sixteen minutes later, `Error downloading RSPM/src/contrib/Archive/ragg/ragg_1.5.2.tar.gz: Get "RSPM/src/contrib/Archive/ragg/ragg_1.5.2.tar.gz": unsupported protocol scheme ""`, "Failed to publish content: Download of the ragg package has failed. Check your manifest.json."

The cause, read from the manifest of `ac92ad2`: ragg, gifski and ncdf4 have `Source` "any" and `Repository` "RSPM", the repository's name in the place of its address; the other 36 have `Repository` "https://packagemanager.posit.co/cran/latest". The workflow installed those three through the pak references `any::ragg`, `any::gifski` and `any::ncdf4`; a package installed so records `RemoteType: any`, and the manifest's snapshot then writes it without an address. Neither the runner nor the container could show this: both install their packages themselves and do not read the manifest. The manifest built on the machine has an address for every package (`https://cloud.r-project.org`).

Mended (`cdb3b11`, pull request [#22](https://github.com/WFS-FEM/DataPortal/pull/22)): the workflow installs the extra packages by their plain names, and `scripts/build_deploy.R` stops, after the manifest is written, unless every package's `Repository` is an http or https address, naming those that have none. Applied to the manifest of `ac92ad2` the check names the three.

The plain names alone did not mend it: in run 46518582726 the new check stopped the build with the same three packages. The workflow had restored the package library cached by the earlier runs, and pak keeps an installed package of the right version however it was installed ("kept 53, added 1"; "ragg 1.5.2 ... any (@1.5.2)"). With the cache versioned afresh (`82a87e8`), run [46519406862](https://github.com/WFS-FEM/DataPortal/actions/runs/46519406862) installed the three again ("ragg 1.5.2 ... RSPM") and passed `build` and `docker`: "manifest.json: every package has the address of a repository (https://packagemanager.posit.co/cran/latest)", 39 packages.

**The second publish worked.** On Holden's word the start-up line of step 6 (`R/runtime.R`) was added to #22, Claude merged it with a merge commit (`5919428`; the merged tree is the branch head's) and started the deploy workflow on `main` (run [46530056343](https://github.com/WFS-FEM/DataPortal/actions/runs/46530056343), all three jobs passed). `deploy` is one commit, `606b53d`: 4,195 files (`R/runtime.R` the one more), each of the 163 that `main` also has the same blob, every one of the manifest's 39 packages with its address. Holden published again and the app answers at

> https://01a22ea8-77ba-f7f1-eb09-ecc0f03dce03.share.connect.posit.cloud/

(the content's own page, for its holder: `https://connect.posit.cloud/holden-harris/content/01a22ea8-77ba-f7f1-eb09-ecc0f03dce03`).

**The app on the host, in headless Chrome 158 (30 Nov 2026, about 23:00 UTC).** A driver page cannot be put on the host, and this Chrome does not let a local page read a page of another site (tried: the driver as a local file with the app in its frame; the frame's document stayed out of reach, with the same-origin rule and site isolation switched off). So the drivers' scripts are run inside the app's own page through the browser's debugging port (`hoard/browser_check/host_cdp.ps1`): the same scripts as on the machine, the app's document in the place of the frame's. A picture taken with a virtual clock (`--virtual-time-budget`) showed "Disconnected from the server"; that was the clock running ahead of the network, not the app, and the pictures here are taken through the debugging port at the real time.

| what | result |
|---|---|
| the page | titled "WFS-FEM Data Portal"; three requests from the machine answered in 0.5 to 0.7 s (69,367 bytes); none of them met a sleeping app, so a start after sleep is not measured yet |
| the Dashboard, window 1500 by 1100 | Shiny connected; every picture loaded (the map, the two histograms, the samples, the four thumbnails, the series), the key information and the red tide reports filled; the map's picture loaded 2.3 s after the page was asked for, the last of the Dashboard's by 2.8 s |
| its geometry against the whole domain's of #19 | 28 of the 32 lines the same, every panel and every picture among them. Four differ: the sidebar's content is 26.4 px shorter (869.23 against 895.63, so the Export Maps button and the keys' hint stand 26.4 px higher) and the footer stands 24 px higher. The host runs shiny 1.15.0 and bslib 0.12.0, the versions the runner installed and the manifest names; the machine has shiny 1.12.0 and bslib 0.9.0 |
| the Data Export page | the driver of #3, 23 lines as on the machine: the summaries, the two refusals, and two downloads fetched, the monthly table with the NetCDF file (93,676 bytes, 0.4 s) and everything for 2018 (412,414 bytes, 1.4 s), each a zip; so zip and ncdf4 work on the host. The month stepped with the keys on both pages |
| the console | one message in each run, from the host's own script and not the app's: "Permissions policy violation: unload is not allowed in this document" (`__assets__/sockjs.min.js`) |
| the pictures' text | DejaVu Sans, the runner's font: the cache the host serves was drawn there |
| the host's badge | "Powered by Connect Cloud", bottom right, over the corner of the red tide reports box and the end of the footer until it is closed |

Not yet looked at on the host: a region's pictures (drawn there at run time), the exports of the Export Maps dialog, and what a visitor waits when the app has stopped. The start-up line, the starts after a stop and the memory are read from the host's own records in step 6. Real downloads in a browser are Holden's.

### Step 6: what the host's own records say (1 Dec 2026)

On 1 Dec 2026 Holden downloaded the app's log and its usage table for the week from Connect Cloud, and read the plan page. Copies of the log and the table are under `hoard/checkpoint_F/host_logs/`. The log covers 30 Nov 2026 22:52 UTC to 1 Dec 2026 15:10 UTC; the table has 239 rows, most of them one minute of serving each, to 17:06 UTC.

**The start-up line.** The app started three times (the publish, and twice after a stop), and printed the same line each time, the temporary folder and the time apart:

```
runtime: R 4.5.1 on x86_64-pc-linux-gnu; ragg 1.5.2; font (sans) DejaVu Sans Book; the cache's folder can be written to: yes; the thumb of 202610 drawn now is the cached file; temporary folder /tmp/RtmpyaDMbK; this line took 0.08 s
```

So the host draws in the font the cache was drawn in, a thumbnail drawn there is the cached file byte for byte, and the app's folder can be written to. The line took 0.08, 0.07 and 0.10 s. The log shows it as `[ERROR]`, as it shows everything R writes with `message()`, "Listening on" among them; no line of the log is a fault of the app.

**The packages.** At this publish the log reads "Connect Cloud is providing all 39 required R packages", ragg 1.5.2, gifski 1.32.0-2 and ncdf4 1.24 among them: with an address in the manifest nothing was downloaded.

**Starts after a stop.**

| | stopped | last connection closed before it | started again | "Loading the previously published content" to "Connected to worker" |
|---|---|---|---|---|
| 1 | 1 Dec 00:13:18 | 00:07:32 (5 min 46 s before) | 02:15:25 | 2.4 s |
| 2 | 1 Dec 02:24:14 | 02:18:27 (5 min 47 s before) | 14:45:42 | 3.0 s |

In the usage table the same two starts are 2.7 s and 3.4 s (the `restore` and `publish` rows). These are the host's times, from the moment it begins to load the app to the app answering; what a visitor waits in the browser has not been timed. The app stopped a little under six minutes after its last connection closed, both times, which is longer than the 5 to 60 s the documentation gives for the worker idle timeout; Holden has not found a setting for it.

**Memory and processor, from the usage table.** Every row has a limit of 1 core and 2,147,483,648 bytes (2 GB), where the plan page says 4 GB.

| run | from | to | hours | core-seconds | memory, the largest in a minute (MB): lowest, median, highest |
|---|---|---|---|---|---|
| 1 (the publish) | 30 Nov 22:52 | 1 Dec 00:13 | 1.35 | 56.5 | 614, 686, 718 |
| 2 | 1 Dec 02:15 | 1 Dec 02:24 | 0.15 | 16.5 | 454, 485, 492 |
| 3 | 1 Dec 14:45 | 1 Dec 17:06 (the table's end) | 2.35 | 108.8 | 455, 644, 717 |

In all, 3.85 hours running and 181.8 core-seconds, 1.3% of one core over that time; in 31 of the 232 minutes of serving the app used more than one core-second, and the most in one minute was 12.0. The memory is 454 to 492 MB after a start and up to 718 MB once pages and exports have been asked for, about a third of the limit. The third run was still going at the table's end, 1 h 57 min after the last closed connection in the log: the log records connections closing and not opening, so a page left open is the likely reason and it is not shown.

**The plan, as its page read on 1 Dec 2026 (Holden's copy).** Free: 4 GB memory, 1 CPU, 20 monthly usage credits, 5 applications; "Memory and processing are used per application and document. Usage credit limits are not currently enforced." The documentation read on 30 Nov 2026 says the limit is enforced from the first usage period on or after 1 Nov 2026; the two do not agree, and the plan page is the later reading. How the credits of an hour are counted for this app is not shown in the table: by the documentation's formula at the limits in the table (1 core, 2 GB) an hour running would be 1.25 credits, and 20 credits 16 hours a month; the 3.85 hours above would be 4.8. That is a calculation, not a figure read from the account. The account's usage page, read by Holden later that day, agrees with it: 5.81 credits for 4 h 38 min of compute time, 1.25 credits an hour; the period resets on 30 Dec 2026.

### Step 7: the landing page live, the deploy step, the close (1 Dec 2026)

**The landing page.** After the merge of pull request #23 (`628a14d`) Pages was enabled with GitHub Actions as its source. The Pages run of that merge (46702378575) had started before and failed at "configure-pages"; run again, it published `landing/`. `https://wfs-fem.github.io/DataPortal/` answers with `landing/index.html` byte for byte (3,977 bytes), and the address of its link answers 200.

**The deploy step of the monthly update.** `scripts/update.R --deploy` ran the deploy command at the end of the update, when the new data is in the local folder only; the deploy workflow builds from `main` on GitHub, so it would have published the old data again and reported success. Holden's decision of 1 Dec 2026 (of two put to him): the flag refuses in that state. `deploy_ready()` (`R/fetch.R`) reads `main` from the remote and compares each product's bundle folder and notes folder with it: changes not committed, and files that differ between the local branch and `origin/main`, are named and the command is not run. `Rscript scripts/update.R --deploy`, alone, is the deploy step once the data: commits are merged; `deploy_checks_remote <- FALSE` in `config/local.R` turns the comparison off for a command that deploys the local folder itself.

| check | result |
|---|---|
| `tests/testthat/test-deploy-ready.R`, on a repository with its own remote under the temporary folder | 30 assertions: the same as the remote, ready; a changed file and a new one not committed, named; a commit not pushed, named, and ready after the push; a commit on another branch, not ready until it is on the remote's `main`; changes outside the data folders do not stop a deploy; the remote ahead, a difference; no git or no such remote, not ready with the reason |
| the suite | 3,733 assertions, 0 failed, 0 skipped |
| the script in a throwaway clone, with `echo` as the deploy command | the folders the same: the command ran, status 0; a file added under the notes folder: "NOT deployed", the file named, the command to run afterwards printed, status 1; with `deploy_checks_remote <- FALSE`: the command ran |
| this repository on 1 Dec 2026 | `data/redtide_5min` and `datasets/redtide_reports/data` the same here and on `origin/main` |

No deploy was started by these checks.

**The exports on the host.** Holden tried them in his browser on 1 Dec 2026: all that he tried work. No times were taken there; the times on the development machine are in the checklist (item 15).

**Moved out of this issue.** The update end to end, from the RedTideMaps pipeline to the deployed app (the checklist's item 17), is #24, by Holden's decision of 1 Dec 2026.
