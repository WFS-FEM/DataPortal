# Issue #10: hosting and deployment

Where the portal is hosted and how it is deployed: start on the Free plan of Posit Connect Cloud, built so the app can move without code changes, and move to a dedicated host (UF PubApps first) only when a stated trigger is met. Issue [#10](https://github.com/WFS-FEM/DataPortal/issues/10), branch `10-hosting-and-deployment`, November 2026. The plan, with the decisions, the options compared and the sources, is `issue10-hosting-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan and the checklist. One difference from #1 and #5: the prices and plan limits in the plan of 19 Nov were read from search-result summaries of the vendor pages, not from the pages opened in full. The plan's section 12 (30 Nov 2026) holds what the Posit Connect Cloud documentation itself says, and what is still open.

## Status (30 Nov 2026)

The decision is made and documented (19 Nov), and the issues it waited for are closed: #2 (exports), #11 (the repository name), #3 and #19. The build has started on the branch. Nothing is deployed yet: the repository is private, the host is not connected, and there is no `deploy` branch and no landing page. Holden decided on 30 Nov that the first deploy is made that day (the plan's H7 to H10).

## Steps

| step | what | evidence | commits |
|---|---|---|---|
| H0 | the decision: options compared (Posit Connect Cloud, UF PubApps, Jetstream2, a cloud VM, NOAA Fisheries Connect, shinyapps.io, Shinylive, others), staged plan agreed | `issue10-hosting-plan.md`; first written in RedTideMaps `docs/hosting/` (commit `4ab757b`) | this folder |
| H2 | the repository name (#11) | `DataPortal`, decided 23 Nov 2026 and renamed on GitHub 24 Nov 2026; the app's public name "WFS-FEM Data Portal" (`docs/issue11_repository-name/`) | the branch of #11 |
| 0 | the state at the start: readiness, the Connect Cloud documentation read, the four decisions of 30 Nov, the baseline, the search of the history before the repository becomes public | "Step 0" below; the plan's section 12 | |
| 1 | the data-root setting, `WFS_PORTAL_DATA` | | |
| 2 | the deployable folder (`scripts/build_deploy.R`) and the deploy workflow, its build half run on the pull request | | |
| 3 | the Dockerfile and its check in CI | | |
| 4 | the landing page as a file, the Pages workflow, the opening sentence of `ATTRIBUTION.md` | | |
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
