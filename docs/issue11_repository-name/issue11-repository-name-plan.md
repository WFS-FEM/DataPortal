# Issue #11 plan: the name of the repository and of the app

Approved by Holden on 23 Nov 2026.

**Decided by Holden, 23 Nov 2026:** the repository becomes `DataPortal`; the app's public name becomes "WFS-FEM Data Portal"; the local folder and the project file take the new name too. The identifiers `WFSPortal` and `WFS_PORTAL_*` stay.

## 1. Context

`WFS-FEM/WFS-Portal` says "WFS" twice. Issue #11 asks for a decision before the name gains addresses a rename breaks; Holden added `DataPortal` as a third candidate (22 Nov 2026) and asked for the app's name to be decided with it. The tool shows red tide maps now and will host the Ecospace outputs (time series and maps of functional groups and fleets), with downloads of data and outputs.

## 2. What the review found

**Today is the cheap moment.** Checked 23 Nov 2026: the remote has `main` only; no open pull request here or in RedTideMaps; the repository is private; there is no Pages site, no deploy and no DOI. Nothing that GitHub does not redirect carries the name yet. Issue #3 has no branch.

**The issue's inventory, checked against the tree** (`WFS-Portal` on 34 lines in 24 files outside `docs/`):

- Seven lines find the root by `WFS-Portal.Rproj`, not six: the six scripts and `tests/testthat/fixtures/make_mini_bundle.R`.
- Also naming the repository, not in the issue: the comment at the top of `datasets/redtide_reports/R/write.R` and `datasets/redtide_reports/SCHEMA.md`.
- The snapshot workflow (`.github/workflows/redtide_reports_snapshot.yml`) holds no repository name and survives a rename.
- "WFS Portal" as a title is in two places only: `config/portal.R` and `DESCRIPTION` (Title). No test names it. The default preset's title is "Red Tide Maps".
- `WFS_PORTAL_*`: 9 lines in code and config, 8 in `tests/testthat/test-export.R`, 1 in `README.md`, plus the docs folders and the browser-check notes.
- RedTideMaps names the portal in `README.md` (6), `run_redtide_maps.R` (4, one a log line), `config.local.example.R`, `scripts/_setup.R`, `scripts/write_bundle.R`, and the bundle's `SCHEMA.md` (4, written by the pipeline).
- A second local folder, `C:\Repos\WFS-FEM\WFS-Portal-26-palette`, sits beside this one; it is empty and holds no clone.

## 3. The comparison

A name is read in three places: on GitHub behind its owner; alone (a clone folder, a fork, an RStudio project, a search); and as the public name of the product (the page title, a landing page, a citation).

| | `WFS-Portal` | `Portal` | `DataPortal` |
|---|---|---|---|
| On GitHub | `WFS-FEM/WFS-Portal`, "WFS" twice | `WFS-FEM/Portal` | `WFS-FEM/DataPortal`, reads as the product's name |
| Beside its siblings | only `WFS-MICE-calibration` has a prefix, and there it is the model's name | like `Ops` | like `RedTideMaps`, `EcospaceBasemap` |
| Alone | says whose it is | says nothing; in ecology "Portal" is the Portal Project (`weecology/PortalData`, the `portalr` package) | says what kind of site; not whose |
| Says what it is for | no | no | yes: "data portal" is what GCOOS and SECOORA call a map viewer with downloads |
| Covers the Ecospace outputs | yes | yes | yes |
| Work | none | the steps below | the steps below |

## 4. The decision and its reasons

1. **Repository: `DataPortal`.**
2. **Public name of the app: "WFS-FEM Data Portal"**, the navbar title of the integrated preset, the `DESCRIPTION` title, later the landing page and the citation. The bare "WFS" of "WFS Portal" is opaque outside the project, and to GIS users WFS is the OGC Web Feature Service, a wrong reading for a site that serves maps and data. The standalone preset keeps "Red Tide Maps".
3. **Identifiers stay: `WFSPortal` (the `Package:` field) and `WFS_PORTAL_*`.** The rule behind all three points: a name that sits behind an owner (GitHub) drops the prefix; a name in a shared namespace (environment variables, an R package name, a public title) keeps the project in it. Renaming the variables would touch the tests, the docs and the browser-check recipe for nothing a user sees. The data-root variable planned in #10 takes the same prefix.
4. **Local folder and project file: both renamed** (`C:\Repos\WFS-FEM\DataPortal`, `DataPortal.Rproj`), so the folder matches GitHub as its siblings do.

## 5. Further ramifications, for the issues they belong to

- **#10, the landing page.** The Pages address is the one address GitHub never redirects. As a project page it would be `wfs-fem.github.io/DataPortal`. An organization site (a repository `WFS-FEM/wfs-fem.github.io`) would give an address that does not carry this repository's name at all; worth deciding there.
- **#10, the first deploy.** Which preset is deployed decides the public name on day one: "Red Tide Maps" (the default) or the umbrella title with one product. If the umbrella is the lasting name, deploying under it from the start avoids a public rename when Ecospace arrives.
- **#13 and any DOI.** Zenodo titles a GitHub release `owner/repo: tag` unless a root `CITATION.cff` gives a title; a root `CITATION.cff` with "WFS-FEM Data Portal" fixes the cited name. The About panel's wording, where "West Florida Shelf Fisheries Ecosystem Modeling" would be spelled out beside the title, is settled there with the rest of the attribution text.
- **#3, downloads.** Where a download must name the portal or its address, it reads one setting (`site$title`, and one address setting), as the issue's comment says.
- **`redtide_reports`.** Its `CITATION.cff` names the host repository only until the dataset is split out at version 1.0.
- **Never create a repository under the old name**: that ends GitHub's redirects.
- **Going public** (#10) makes the name searchable; settle it before then.

## 6. Steps

1. **Record the decision** as a comment on #11 (the three choices, the comparison table, the corrected inventory, the ramifications for #10, #13 and #3) and tick its first task.
2. **Rename on GitHub first** (Holden or an organization owner: Settings, General, Repository name). Old web and git addresses redirect from then on, so nothing in the tree points at a name that does not exist yet.
3. `git remote set-url origin https://github.com/WFS-FEM/DataPortal.git` here; check the second folder `WFS-Portal-26-palette` (update or delete) and any clone on another machine.
4. Holden creates the branch from issue #11. Commits split by type:
   - **build**: the seven root finders test `file.exists("DESCRIPTION") && file.exists("app.R")` instead of the project file (`scripts/check_packages.R`, `export.R`, `fetch_bundle.R`, `prerender.R`, `render_dashboard.R`, `update.R`, `tests/testthat/fixtures/make_mini_bundle.R`); `git mv WFS-Portal.Rproj DataPortal.Rproj`, the rename only (Holden's local RStudio lines stay uncommitted; a stated exception to the never-commit rule, done with RStudio closed).
   - **feat**: `config/portal.R` title and the `DESCRIPTION` Title line.
   - **docs**: `README.md` (heading, clone commands, links), the link in `R/about.R`, the comments in `R/fetch.R` and `R/product.R` (to "the portal root", the wording `R/export.R` and `R/provenance.R` already use), and in `datasets/redtide_reports/`: `CITATION.cff`, `README.md`, `SCHEMA.md`, the comment in `R/write.R`, the user agent in `R/fetch.R`, the default `repo` in `R/compile.R`.
   - **docs**: this folder (README, checklist, plan).
5. **Left to their next rebuild**, not edited by hand (md5 manifests): `datasets/redtide_reports/data/meta.json` and `data/SCHEMA.md`, `data/redtide_5min/SCHEMA.md`, the fixtures `mini_bundle/` and `mini_notes/` with the two description strings in `make_mini_bundle.R`. Their old address redirects meanwhile.
6. **RedTideMaps**, a small pull request: `README.md`, `run_redtide_maps.R`, `config.local.example.R`, `scripts/_setup.R`, `scripts/write_bundle.R`; the bundle's `SCHEMA.md` text changes at the next bundle with a schema note. `docs/` there stays as history.
7. Pull request, Holden's review, merge commit.
8. **Local folder**, last: the Claude Code memory notes copied from the old folder's key to the new one and the names inside them updated; Holden renames `C:\Repos\WFS-FEM\WFS-Portal` to `DataPortal` with RStudio and Claude Code closed, and checks his untracked `.Rbuildignore` and any absolute path in the gitignored `hoard/` scripts. Old transcripts stay under the old key.
9. Update #10 (decision H6, task A1, checklist item 6, the Pages address) and close #11.

## 7. Verification

- `testthat::test_dir("tests/testthat")` from the root: 1,046 assertions before, 0 failed after; the dataset's own tests.
- Each script's root finder from the root and through `--file` from another folder (`scripts/check_packages.R` is the quick one).
- The app started with `WFS_PORTAL_CONFIG=config/portal.R`: the navbar shows the new title; the default preset still shows "Red Tide Maps".
- `git grep -n "WFS-Portal" -- . ':!docs'` returns only the files of step 5.
- `git fetch` and `git push` against the new address; the old address resolves to the new name.
- The snapshot workflow: one manual run on `main` (it commits only when FWC's page changed).
- Claude Code cloud sessions and the Claude GitHub App reach the repository under the new name (the issue's last task).
