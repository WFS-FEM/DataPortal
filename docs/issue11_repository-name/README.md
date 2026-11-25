# Issue #11: the name of the repository and of the app

The repository is `WFS-FEM/DataPortal` and the app's public name is "WFS-FEM Data Portal" (Holden's decision of 23 Nov 2026; renamed on GitHub by Holden on 24 Nov 2026); the project file and the local folder take the new name too. The identifiers `WFSPortal` (the `Package:` field of `DESCRIPTION`) and `WFS_PORTAL_*` stay. Issue [#11](https://github.com/WFS-FEM/DataPortal/issues/11), branch `11-renamerepository`, pull request [#17](https://github.com/WFS-FEM/DataPortal/pull/17), November 2026. The plan, with the comparison of the three candidates, the reasons and what follows for #10, #13 and #3, is `issue11-repository-name-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan, the figures and the checklist; every number here comes from a test or a command that was run. The older docs folders keep the name `WFS-Portal` where they have it, as history.

## Steps

| step | what | evidence | commits |
|---|---|---|---|
| 0 | the decision: three candidates compared (`WFS-Portal`, `Portal`, `DataPortal`), the app's name decided with it, the inventory of #11 checked against the tree | the plan, sections 2 to 4; Holden's three choices of 23 Nov 2026 | this folder |
| 1 | the decision recorded on #11 and its first task ticked (Holden, 24 Nov 2026) | the comment "Decision, 23 Nov 2026" on the issue | |
| 2 | the repository renamed on GitHub and the branch created from the issue (Holden, 24 Nov 2026); the remote of this clone updated | the old address answers for git and for `gh` with the new repository | |
| 3 | the tree: seven root finders that no longer name the project file, the project file renamed; the title of the integrated preset and the `DESCRIPTION` title; the README, the About link, two comments, and the prose, the user agent and the default `repo` of `redtide_reports` | 19 files, 26 lines changed, and the rename; `WFS-Portal` outside `docs/` from 34 lines in 24 files to 12 lines in 8; 1,046 assertions, 0 failed, and 337, 0 failed, in the dataset's suite; the title in headless Chrome | 1501551 (build), 259eda1 (feat), f549bf1 (docs) |
| 4 | the checks that the rename breaks nothing in the workflow: every script in the working tree, a fresh clone from the new address through the quick start and the monthly update, the app, the snapshot workflow | "The checks of step 4" below | docs |
| 5 | RedTideMaps: its README, its comments and the log line of step 9 | RedTideMaps pull request [#30](https://github.com/WFS-FEM/RedTideMaps/pull/30) (13 lines in 5 files) | 0cb3b78 there |
| 6 | Holden's review, the merge (a merge commit) | pull request #17 merged on 24 Nov 2026 as `485db0a`, and RedTideMaps #30 as `d314efe`, each by a merge commit at Holden's word; the two merged branches deleted, on GitHub and locally | 485db0a (the merge) |
| 7 | the local folder renamed (Holden, with RStudio and Claude Code closed); the Claude Code memory notes under the new folder's key | done by Holden, 24 Nov 2026; checked that day at the start of the session of #3: the session runs in `C:\Repos\WFS-FEM\DataPortal`, no folder `WFS-Portal` is left beside it, the notes under the new key equal the old key's copy, and the suites pass in the renamed folder (1,046 and 337 assertions, 0 failed) | |
| 8 | #10 updated (its checklist item 6 and the row H2 of its README are filled here; the issue's own text is Holden's); #11 closed | #11 closed by Holden, 24 Nov 2026; the task "Repository name: #11" ticked in the text of #10 | |

## What changed in the tree (step 3)

- **The root finders.** Six scripts (`scripts/check_packages.R`, `export.R`, `fetch_bundle.R`, `prerender.R`, `render_dashboard.R`, `update.R`) and `tests/testthat/fixtures/make_mini_bundle.R` took the working directory for the root when it held `WFS-Portal.Rproj`. They now test for `DESCRIPTION` and `app.R`, so no script depends on the project file's name. The dataset folder has a `DESCRIPTION` and no `app.R` and is not taken for the root.
- **The project file.** `WFS-Portal.Rproj` is `DataPortal.Rproj`: a rename only, made with RStudio closed; Holden's local RStudio lines stay uncommitted. His untracked `.Rbuildignore` holds `^.*\.Rproj$`, which covers the new name.
- **The title.** `config/portal.R`: "WFS-FEM Data Portal". `DESCRIPTION`, Title: "WFS-FEM Data Portal, the interactive viewer and data portal of the West Florida Shelf Fisheries Ecosystem Modeling project: the red tide maps and, later, the Ecospace outputs". `config/redtide.R`, the default, keeps "Red Tide Maps".
- **The repository's name as prose or a link.** `README.md` (the heading, the clone commands, the links of the status paragraph, a first sentence that names the app, the preset's title); the link to `redtide_reports` in `R/about.R`; the comments in `R/fetch.R` and `R/product.R`, now "the portal root" as in `R/export.R` and `R/provenance.R`; in `datasets/redtide_reports/`: `CITATION.cff`, `README.md`, `SCHEMA.md`, the comment in `R/write.R`, the user agent in `R/fetch.R`, the default `repo` in `R/compile.R`.
- **Left to their next rebuild** (12 lines in 8 files): `data/redtide_5min/SCHEMA.md` (4, written by RedTideMaps), `datasets/redtide_reports/data/SCHEMA.md` and `data/meta.json` (the compile step copies the first and writes the second), the fixtures `mini_bundle/SCHEMA.md`, `mini_bundle/layers.csv`, `mini_notes/SCHEMA.md`, `mini_notes/meta.json`, and the two description strings in `make_mini_bundle.R` that the fixture bundle is written from. The old address redirects.

## The checks of step 4 (24 Nov 2026)

**In the working tree, on the branch.**

| check | result |
|---|---|
| `testthat::test_dir("tests/testthat")` | 1,046 assertions, 0 failed, 0 skipped (the count before this issue) |
| the dataset's suite, from `datasets/redtide_reports/` | 337 assertions, 0 failed |
| `scripts/check_packages.R` from the root, through its path from another folder, and from the dataset folder | the package versions each time |
| `scripts/prerender.R redtide` | nothing to render: 0 months rendered, 502 up to date under `42c21f97` (2.0 s) and under `3d4bbc34` (1.6 s). The cache keys do not depend on the name |
| `tests/testthat/fixtures/make_mini_bundle.R` | 12 files written; the tracked fixture unchanged (`git status` clean) |
| `scripts/export.R redtide map 201809` and `dashboard 201809 --dpi 150` | 0.3 s and 135 KB; 0.6 s and 401 KB |
| `scripts/export.R redtide map 201810`, through the script's path from another folder | 0.4 s, 137 KB |
| `scripts/render_dashboard.R redtide 201809` | 0.6 s, 288 KB |
| the ignored and local files | `cache/`, `manifest.json`, `config/local.R` and the dataset's `config.local.R` hold neither the old name nor this folder's path. RStudio's own `.Rproj.user/` names the old folder path in 4 files (the files pane, the source index, the notebook paths) |

**In a fresh clone**: this branch at `f549bf1`, cloned from `https://github.com/WFS-FEM/DataPortal.git` into a folder named `DataPortal` (82 MB), no local settings.

| check | result |
|---|---|
| the quick start: `scripts/check_packages.R` | the package versions |
| `scripts/fetch_bundle.R redtide_5min --github --commit 9d16411` | 94 files, 9.95 MB, schema 1.1, the manifest verified; 0 added, 0 removed, 0 modified |
| `scripts/prerender.R redtide`, from nothing | 502 months in each palette under the same two keys as the working tree (the red palette: 1,507 files, 31.0 MB, 49.0 s; the rainbow: 2,515 files, 61.5 MB) |
| `scripts/export.R redtide map 201809` | 0.3 s, 135 KB |
| the monthly update as the root README gives it, `scripts/update.R redtide_5min --notes`, with `config/local.R` copied from its example (the local RedTideMaps clone, at `09b008a`) | the fetch (the bundle unchanged; `FETCH.json` only); the notes rebuild in 110 s (redtide_reports 0.9.1, 2,244 reports, months 198501 to 202611); the pre-render, 0 months rendered and 502 up to date, 4 s; the tests, 1,046 assertions, 21 s; "Update done" |
| what that rebuild wrote | `data/meta.json`: `"repo": "WFS-FEM/DataPortal"`; `data/SCHEMA.md`: "the DataPortal viewer". The files under the manifest take the new name at the next monthly update, as planned |
| the app from the clone, headless Chrome 157 | the page title and the navbar "Red Tide Maps"; the map from `cache/redtide_5min/42c21f97/`; the About link at `WFS-FEM/DataPortal`; no console message |

**GitHub under the new name.**

| check | result |
|---|---|
| fetch and push at the new address | the branch pushed; `gh` resolves `WFS-FEM/DataPortal` from the remote |
| the old address | `git ls-remote https://github.com/WFS-FEM/WFS-Portal.git` lists the same heads; `gh repo view WFS-FEM/WFS-Portal` answers with `DataPortal` |
| the snapshot workflow, one manual run on `main` (run 45424970605) | success in every step; FWC's page had changed, and the run pushed `ab42447`, "data: FWC status page snapshot 2026-11-24 (report of 2026-11-20)", to `main`. The run history of the workflow carried over |

**The app's title** (23 Nov 2026, headless Chrome 157, the app on port 8771): with `WFS_PORTAL_CONFIG=config/portal.R` the page title and the navbar read "WFS-FEM Data Portal" (`figures/portal_preset_title.png`); with the default preset both read "Red Tide Maps". No console message in either.

**Not checked here, Holden's.** RStudio opening the project from `DataPortal.Rproj` (confirmed by Holden, 24 Nov 2026); a clone on another machine; Claude Code cloud sessions and the Claude GitHub App under the new name.

## What is left

- The local folder is renamed (step 7; Holden, 24 Nov 2026). Ignored files that hold the old path and are written again when next used: `docs/issue15_gif-animation/hoard/browser_check/browser_check.sh` and 22 frame lists under `docs/issue15_gif-animation/hoard/frames/`. The empty folder `C:\Repos\WFS-FEM\WFS-Portal-26-palette` holds no clone and can go.
- The 12 lines of step 3 at their next rebuild; the bundle's `SCHEMA.md` with a schema note at the next bundle (RedTideMaps).
- For #10: the landing page's address and the preset of the first deploy; for #13: a root `CITATION.cff` with the app's name (the plan, section 5).

## Files

| file | what |
|---|---|
| `issue11-repository-name-plan.md` | the plan as approved on 23 Nov 2026: the findings, the comparison, the decision and its reasons, the ramifications, the steps |
| `checklist.md` | the verification items with their results |
| `figures/portal_preset_title.png` | the integrated preset in headless Chrome, 1500 by 1100, with the new title |

## Related

- #10 (hosting): the name was its task A1; the landing page's address and the preset of the first deploy are decided there.
- #13 (attribution and citation): a root `CITATION.cff` fixes the cited name; the About panel's wording is settled there.
- #3 (data portal): a download that names the portal reads one setting.
- RedTideMaps [#30](https://github.com/WFS-FEM/RedTideMaps/pull/30): its README and comments; the bundle's `SCHEMA.md` changes at the next bundle.
