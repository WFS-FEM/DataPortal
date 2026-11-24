# Issue #10 checklist: hosting and deployment

The verification of the plan (`issue10-hosting-plan.md`), filled in as the steps complete. "checked" names the evidence (a page read on a date, a workflow run, a test count); the items left to Holden say so. Items 1 to 6 are section A of the issue, 7 to 12 section C, 13 to 18 section D.

| # | item | result |
|---|---|---|
| 1 | The Free plan terms read on the live page (connect.posit.cloud/plans): publishing from a private repository; monthly active hours and whether enforced; memory and CPU | Holden's |
| 2 | The repository's visibility decided (public or private) | Holden's |
| 3 | The attribution wording and the funding acknowledgment line confirmed with FWC-FWRI and the USF Optical Oceanography Laboratory (`ATTRIBUTION.md`) | Holden's |
| 4 | The Posit Connect Cloud GitHub App installed on WFS-FEM by an organization owner; the Connect Cloud account under a lab or project email; the holder named in the README | Holden's |
| 5 | The HiPerGator question asked (the plan's section 3 has the message); the answer recorded here | Holden's |
| 6 | The repository name decided (#11), and the rename done if that is the decision | decided by Holden, 23 Nov 2026: `DataPortal`, the app "WFS-FEM Data Portal"; renamed on GitHub by Holden, 24 Nov 2026, before any Pages site, deploy or DOI (`docs/issue11_repository-name/`). Open for this issue from that decision: the landing page's address and the preset of the first deploy (the plan of #11, section 5) |
| 7 | The deploy workflow runs by hand and publishes one commit to `deploy`; `main` gains no cache and no manifest | |
| 8 | The `deploy` branch holds only what the app reads; `datasets/redtide_reports/raw/`, `checks/`, `docs/` and `tests/` absent; its size recorded | |
| 9 | `manifest.json` written in CI lists the cache and names `shiny`, `bslib`, `jsonlite` and what the exports need | |
| 10 | The Docker image builds in CI and the app answers on its port; the image draws a PNG at run time (the lazy render and the exports) | |
| 11 | The data-root setting: the app starts with the bundle and the cache outside the app folder; the tests pass with it unset | |
| 12 | The landing page is live under WFS-FEM and links to the app | |
| 13 | The app on Connect Cloud from the `deploy` branch: the map, the series, the thumbnails and the reports box work; the console clean | |
| 14 | Cold-start time after idle sleep, and memory at rest | |
| 15 | The exports on the host: one map, one dashboard, a 120-month zip, the year pages for the whole record; time and peak memory of each | |
| 16 | Whether the app's folder is writable on the host (the lazy render writes into `cache/`) | |
| 17 | One monthly update end to end on the new path (`scripts/update.R redtide_5min --notes`, the commit, the deploy workflow) | |
| 18 | The README's "Deployment" and "Monthly update" sections name the host and the deploy step; the monthly checklist has the usage check | |
