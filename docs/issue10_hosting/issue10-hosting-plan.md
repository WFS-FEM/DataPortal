# WFS-Portal #10: hosting and deployment

Issue: https://github.com/WFS-FEM/WFS-Portal/issues/10 (19 Nov 2026). Plan agreed 19 Nov 2026.

This plan was first written in RedTideMaps as `docs/hosting/wfs-portal-hosting.md` (commit `4ab757b`, branch `claude/gallant-keller-0gl0pu`) and moved here, corrected against this repository.

## Context

Decision D1 of RedTideMaps #23 left hosting "undecided until a constraint forces it" and asked for a portable app: light dependencies, no host-specific code, deployable from the app folder. Part 1 (#1) and the reports box (#5) are built, exports (#2) are in progress, and the README still says "No host is chosen yet". Holden asked for a decision that covers choosing now or later, growth into an Ecospace results portal, speed with large data, stability with monthly updates, ownership by WFS-FEM, and university or NOAA resources.

**How the figures were sourced.** The Posit, UF Research Computing and other vendor pages could not be opened from the session that wrote this plan. Every price and limit below comes from search-result summaries of the cited pages. Section 10 lists what must be confirmed on the live pages before money or dates are committed. The Claude Code and GitHub documentation pages cited were opened in full.

**Brought up to date on 30 Nov 2026.** The Posit Connect Cloud documentation was read page by page before the build, and Holden made four more decisions (H7 to H10). Section 12 holds both, and says where sections 1 to 11 no longer stand.

## 1. Decisions (Holden, 19 Nov 2026)

- H1 Staged hosting. Start on the Free plan of Posit Connect Cloud, built so the app can move without code changes. Move to a dedicated host only when a trigger of section 6 is met.
- H2 Dedicated host, if needed: UF PubApps first (it needs a HiPerGator group); NSF Jetstream2 or a small cloud VM otherwise.
- H3 The host tracks a `deploy` branch that CI builds, never `main`. The pre-render cache and `manifest.json` stay untracked on `main`. This settles the open cache question of RedTideMaps #23.
- H4 Portability is four pieces in this repository: a manifest, a Dockerfile with a CI smoke test, one data-root setting, and an org-owned landing page (section 4).
- H5 Sequencing: sections C and D of the issue (the build and the first deploy) wait until #2 merges, because the exports add run-time rendering whose memory and graphics needs the host must carry.
- H6 The repository name (keep `WFS-Portal` or rename to `Portal`) is decided in its own issue, #11, before the landing page, the first deploy or any DOI.

| Stage | Host | Cost | Purpose |
|---|---|---|---|
| 0 | none | $0 | Confirm plan terms, repository visibility, attribution, account ownership (section 3) |
| 1 | Posit Connect Cloud, Free | $0 | The red tide product live; republished from this repository on each monthly update |
| 1.5 | Same host; data in object storage and GitHub Releases | $0 up to 10 GB on Cloudflare R2 | Ecospace layers as Parquet and COG, read on demand; downloads as pre-built files |
| 2 | UF PubApps (needs a HiPerGator group) | about $300/yr | 2 vCPU, 16 GB RAM, always on, `*.rc.ufl.edu` address, data beside HiPerGator |

## 2. Choosing now versus waiting

Reasons to start now:

- The app is small (a 9.7 MB bundle, a 4.1 MB notes folder, about 29 MB of pre-rendered PNGs per product) and imports only `shiny`, `bslib` and `jsonlite`, so a free plan carries it and nothing is locked in.
- Collaborators can see and comment on a live app.
- It forces the decisions that are cheap now and costly later: the cache, the deploy path, the update workflow.
- UF procurement and a HiPerGator group have lead time; asking now costs nothing.

The reason to wait is that the Ecospace data shape is unknown, so a paid or self-administered host chosen today could be the wrong size. The staged plan spends nothing until that data exists. Waiting does not resolve the unknown itself.

## 3. Stage 0: before the first deploy

The items of section A of the issue. None needs code.

1. Read https://connect.posit.cloud/plans and confirm two Free plan points: whether it publishes from a private repository, and whether monthly active hours are enforced. Plan for the stricter reading: a public repository and 20 active hours per month.
2. Decide whether this repository can be public.
3. Confirm the attribution wording and the funding acknowledgment line with FWC-FWRI and the USF Optical Oceanography Laboratory (`ATTRIBUTION.md`). With a public app this gates the first deploy.
4. A WFS-FEM organization owner installs the Posit Connect Cloud GitHub App on the organization. The Connect Cloud account sits under a lab or project email, not a personal login, and the README records who holds it.
5. Ask whether the Chagaris lab has a HiPerGator group. The PubApps trial is one-time and lasts 3 months, so it is not started until Ecospace data exists.

Message for item 5:

> David, a quick question for planning where the WFS-Portal Shiny app is hosted long term. Does the lab have a HiPerGator group (UF Research Computing allocation)? UF RC's PubApps service hosts public Shiny apps for HiPerGator groups at about $300 per year, and it is our first choice if the Ecospace outputs outgrow the free host we are starting on. No action needed now beyond a yes or no.

## 4. Stage 1: Posit Connect Cloud Free, built to move

### What the repository already provides

- `app.R` reads its preset from the environment variable `WFS_PORTAL_CONFIG` (a file path), else `config/active.R`, else `config/redtide.R`. A host selects the integrated portal by setting `WFS_PORTAL_CONFIG=config/portal.R`.
- `ensure_cache()` and the lazy render in `R/cache.R` mean the app starts without a cache and renders a missing panel on first use. A deploy without the cache works, slowly.
- `scripts/update.R --deploy` runs the `deploy_cmd` of `config/local.R`. The deploy step plugs in there.
- `manifest.json`, `cache/` and `rsconnect/` are gitignored on `main`.
- `.github/workflows/redtide_reports_snapshot.yml` commits to `main` on Wednesday and Friday nights when a report is new.

### Deploy path (H3)

1. A workflow started by hand (`workflow_dispatch`) pre-renders the cache with `scripts/prerender.R`.
2. It assembles the deployable folder: `app.R`, `R/`, `config/`, `www/`, `data/`, `datasets/redtide_reports/data/`, `cache/`, `DESCRIPTION`, `ATTRIBUTION.md`, and a `manifest.json` written there by `rsconnect::writeManifest()`.
3. It leaves out `datasets/redtide_reports/raw/` (32 MB), `datasets/redtide_reports/checks/`, `docs/` and `tests/`.
4. It publishes that folder as the single commit of the `deploy` branch.
5. Connect Cloud tracks `deploy` and republishes on push.

Tracking `main` instead would republish the app on every snapshot commit and would need the cache committed there.

Fallback if branch tracking proves unreliable: the same workflow publishes with `rsconnect::deployApp()` (recent rsconnect releases support Connect Cloud, including `appId=`), with a Connect Cloud token stored as a repository secret.

### Portability pieces (H4)

| Piece | Why |
|---|---|
| `manifest.json` from `rsconnect::writeManifest()`, written in CI | Connect Cloud needs a manifest or an `renv.lock`. The manifest alone is enough, so renv stays deferred. |
| `Dockerfile` plus a CI job that builds the image and checks that the app answers on its port | Keeps the PubApps (Podman), Jetstream2 and VM routes working while unused. |
| One data-root setting, an environment variable beside `WFS_PORTAL_CONFIG`, read where `app.R` builds `file.path("data", ...)` and the cache path | The bundle and the cache can later live on a mounted volume or in object storage without touching the modules. |
| A GitHub Pages landing page under WFS-FEM that links to the live app | Papers, reports and partners cite an org-owned address, so a host move never breaks a link. |

No host-specific code enters the app. Host differences live in the workflow, the Dockerfile and environment variables.

### Templates (untested)

These have **not been run**. They are starting points for section C of the issue, to be tested in this repository after #2 merges.

Deploy workflow, `.github/workflows/deploy.yaml`:

```yaml
name: deploy
on:
  workflow_dispatch:

permissions:
  contents: write

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: r-lib/actions/setup-r@v2
        with:
          r-version: "4.5.1"
          use-public-rspm: true
      - uses: r-lib/actions/setup-r-dependencies@v2
      - name: Pre-render the cache
        run: Rscript scripts/prerender.R redtide
      - name: Assemble the deployable folder
        run: |
          site="$RUNNER_TEMP/site"
          mkdir -p "$site/datasets/redtide_reports"
          cp -r app.R R config www data cache DESCRIPTION ATTRIBUTION.md "$site/"
          cp -r datasets/redtide_reports/data "$site/datasets/redtide_reports/"
          (cd "$site" && Rscript -e 'rsconnect::writeManifest()')
      - name: Publish the deploy branch
        run: |
          cd "$RUNNER_TEMP/site"
          git init -q -b deploy
          git config user.name "github-actions[bot]"
          git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
          git add -A
          git commit -q -m "deploy: $(date -u +%F) from ${GITHUB_SHA::7}"
          git push --force "https://x-access-token:${{ github.token }}@github.com/${{ github.repository }}" deploy
```

Notes on the workflow:

- `scripts/prerender.R` takes a product id (`redtide`); one line per enabled product when more exist.
- `deploy` holds one commit, replaced on each run, so cache history does not accumulate. Whether Connect Cloud republishes cleanly after a force-push is unconfirmed; if it does not, commit on top of the existing branch instead.
- `${{ github.repository }}` keeps the workflow valid after a repository rename.

Dockerfile:

```dockerfile
FROM rocker/r-ver:4.5.1
RUN R -q -e 'install.packages(c("shiny", "bslib", "jsonlite"))'
WORKDIR /app
COPY . /app
ENV WFS_PORTAL_CONFIG=config/portal.R
EXPOSE 3838
CMD ["R", "-q", "-e", "shiny::runApp('/app', host = '0.0.0.0', port = 3838)"]
```

Notes on the Dockerfile:

- Build it from the assembled folder, so the image carries the cache.
- The lazy render and the exports of #2 draw at run time. The image needs a working PNG device (`capabilities("png")`) or `ragg` with its system libraries, and whatever the TIFF and PDF exports use. Settle this after #2 merges.

Smoke test for CI, after `docker build -t wfs-portal .`:

```bash
docker run -d --name wfs -p 3838:3838 wfs-portal
```

```bash
curl --fail --retry 10 --retry-delay 3 --retry-connrefused http://localhost:3838/
```

### Monthly update on this path

1. In RedTideMaps: run the pipeline, commit the deliverables and the bundle, push. The look at the `Hulls:` line stays manual.
2. Here: `Rscript scripts/update.R redtide_5min --notes`, then commit and push, as the README describes.
3. Start the deploy workflow by hand, or through `deploy_cmd`.
4. Check active hours and memory on the Connect Cloud usage page.

## 5. Speed and data size

The data layout affects speed more than the choice of server. The server matters for memory per session, cold starts after idle sleep, and whether data is local or fetched over the network.

### Exports (#2)

Issue #2 adds downloads rendered at run time: single images, zips of up to 120 months of maps, and PDF year pages for the whole record. These use more memory and time per session than the viewer, which serves pre-rendered PNGs. Measure both on the Free plan at the first deploy (section D of the issue) and record them in the checklist.

### Sizing sketch for Ecospace layers

On the current 5-arcminute grid over the current month range:

- 78 x 66 = 5,148 cells
- 5,148 x 504 months = 2,594,592 values per layer
- at 4 bytes per value: 10.4 MB per layer, uncompressed
- 80 layers: about 830 MB per variable per model run

The layer count of 80 is illustrative, not the model's functional group count. Land cells and compression reduce these figures; more variables, runs or months raise them. Replace the sketch with the real run metadata. It points to gigabytes, not terabytes, which stage 1.5 can carry.

### Layout for Ecospace outputs (stage 1.5)

- Tables and time series (biomass, catch, mortality rates) as Parquet, queried with `arrow` or `duckdb`, so the app reads only the rows a user selects.
- Maps as cloud-optimized GeoTIFF, or pre-rendered PNGs as the red tide product does now.
- Downloads as pre-built files served from storage (Cloudflare R2, or GitHub Releases at under 2 GiB per file), not assembled inside a user session.
- Versioned data releases on Zenodo, which gives each release a DOI.
- Dense layers do not go in text CSV; the plan of RedTideMaps #23 notes they "reach hundreds of MB as text".

Parquet readers and a COG reader are new dependencies. Pre-rendered PNGs keep the list short.

## 6. Move triggers

Any one of these moves the portal off the Free plan. The first step is usually stage 1.5 or a paid Connect Cloud plan, not a new host.

- Usage credits (active hours, in the figures of 19 Nov; section 12) or memory limits are reached in two consecutive months.
- App data no longer fits GitHub's limits (100 MiB per file, about 1 GB per repository).
- A user session needs more memory than the plan allows.
- Cold starts draw complaints, or the app must be always on.
- A funder or partner requires an institutional address.

## 7. Stage 2 options

| Option | Cost | Upkeep | Notes |
|---|---|---|---|
| UF PubApps | about $300/yr for 2 vCPU, 16 GB RAM; extra storage $140 to $300 per TB-year | Moderate: Podman containers under systemd, reached by SSH from HiPerGator | Needs a HiPerGator group. Public `*.rc.ufl.edu` address with TLS and a dev twin. Data on /blue or /orange. Free one-time 3-month trial. |
| NSF Jetstream2 via ACCESS | Free allocation by proposal | High: own VM, periodic renewal | Supports always-on gateways and persistent IPs. Shiny use and long-running public apps on a free allocation not confirmed. |
| Cloud VM (AWS Lightsail, DigitalOcean) | $24 to $48/mo for 4 to 8 GB RAM | High: patching, TLS, uptime | Shiny Server Open Source or ShinyProxy. UF cloud purchases go through UFIT. |
| Connect Cloud paid | Basic $19/mo; Enhanced $59/mo | None | Enhanced adds a custom domain with TLS. Works with the stage 1.5 layout. |
| NOAA Fisheries Posit Connect | none to the project | none to the project | NMFS staff accounts only. Possible only if a NOAA co-investigator owns the deployment. |

PubApps deployment sketch: GitHub Actions builds the image of section 4 and pushes it to GHCR; the PubApps instance runs it with Podman under systemd and pulls updates on a timer.

## 8. Options ruled out

| Option | Reason |
|---|---|
| shinyapps.io | Being retired into Connect Cloud (active until 2026-12-31; free accounts migrate from 2027-01-28). |
| Shinylive on GitHub Pages | All data downloads to the browser; Pages sites are capped at 1 GB. Workable for the red tide product alone, not for Ecospace. |
| Hugging Face Spaces | Free tier status uncertain in 2026. |
| FSU and USF research computing | No Shiny hosting service found. |
| Licensed Posit Connect, self-hosted | Priced for enterprises; far more than one public app needs. |

GCOOS ERDDAP and GRIIDC do not host apps but are candidates for archiving and serving the model outputs.

## 9. Ownership

- Code: this repository, under WFS-FEM.
- Deploys: GitHub Actions here; Connect Cloud connected through the organization's GitHub App installation.
- Hosting account: a lab or project identity, with the holder recorded in the README.
- Public address: the WFS-FEM GitHub Pages landing page.

## 10. To confirm on the live pages

- **Connect Cloud Free plan**: the public-repository requirement; 20 active hours per month and whether enforced; 4 GB memory and 2 CPU. The published figures date from the December 2024 beta.
- **Connect Cloud**: idle sleep and cold-start time (one forum report of 10 to 30 s); behavior after a force-push to the tracked branch; whether the app's folder is writable at run time (the lazy render writes into `cache/`).
- **UF PubApps**: current price; disk (40 GB local, with 1 TB data storage on one page); extra storage at $140 or $300 per TB-year; whether collaborators outside UF can sign in to restricted apps.
- **Jetstream2**: whether a free ACCESS allocation covers a long-running public Shiny app.
- **Cloud VM prices**: taken from third-party listings.
- **Ecospace outputs**: layer count, variables, runs, month range, precision.

## 11. Sources

Posit Connect Cloud

- Plans: <https://docs.posit.co/connect-cloud/user/account/plans.html>
- Usage and credits: <https://docs.posit.co/connect-cloud/user/usage.html>
- Publishing limits: <https://docs.posit.co/connect-cloud/user/publish/>
- Republish on push: <https://docs.posit.co/connect-cloud/user/publish/republish.html>
- R dependencies (manifest or renv.lock): <https://docs.posit.co/connect-cloud/how-to/r/dependencies.html>
- Beta announcement with plan figures: <https://docs.posit.co/connect-cloud/whats-new/posts/2024-12-01-connect-cloud-beta.html>
- Custom domains: <https://docs.posit.co/connect-cloud/whats-new/posts/2026-01-02-custom-domains-now-supported.html>
- shinyapps.io migration: <https://docs.posit.co/connect-cloud/user/shinyapps-migration.html>
- rsconnect release notes: <https://rstudio.github.io/rsconnect/news/index.html>

UF Research Computing

- Web hosting (PubApps): <https://docs.rc.ufl.edu/services/web_hosting>
- Shiny guide: <https://docs.rc.ufl.edu/services/web_hosting/shiny>
- Price list: <https://www.rc.ufl.edu/get-started/price-list/>
- Trial allocation: <https://docs.rc.ufl.edu/resources/trial>
- UFIT public cloud: <https://it.ufl.edu/hosting/services/public-cloud>

Other hosts

- Jetstream2: <https://kb.iu.edu/d/bfde>
- NOAA Fisheries Posit Connect: <https://nmfs-opensci.github.io/nmfs-connect>
- FSU RCC Open OnDemand: <https://docs.rcc.fsu.edu/hpc/ood>
- USF CIRCE: <https://wiki.rc.usf.edu/index.php/Connecting_To_CIRCE>
- AWS Lightsail bundles: <https://docs.aws.amazon.com/lightsail/latest/userguide/amazon-lightsail-bundles.html>
- Hugging Face Spaces: <https://huggingface.co/docs/hub/en/spaces-overview>

Data, storage and GitHub

- GitHub large files: <https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github>
- GitHub Pages limits: <https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits>
- GitHub Releases: <https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases>
- Renaming a repository: <https://docs.github.com/en/repositories/creating-and-managing-repositories/renaming-a-repository>
- Cloudflare R2 pricing: <https://developers.cloudflare.com/r2/pricing>
- Zenodo versioning: <https://zenodo.org/help/versioning>
- GCOOS ERDDAP data provider form: <https://gcoos5.geos.tamu.edu/erddap/dataProviderForm.html>
- GRIIDC model data guidance: <https://griidc.org/media/model_data_guidance.pdf>

## 12. Brought up to date, 30 Nov 2026

Sections 1 to 11 stand as agreed on 19 Nov 2026, except where this section says otherwise. The repository is `WFS-FEM/DataPortal` since 24 Nov 2026 (#11); the issue is <https://github.com/WFS-FEM/DataPortal/issues/10>.

### Decisions (Holden, 30 Nov 2026)

- H7 The first deploy is made on 30 Nov 2026, once the build of section C is merged. The attribution wording goes live as it stands, as provisional; #13 stays open and no longer gates the deploy.
- H8 The landing page is the project page of this repository, `https://wfs-fem.github.io/DataPortal/`. An organization site (`wfs-fem.github.io`) was the other choice.
- H9 The first deploy carries the integrated preset, `config/portal.R`: the public name is "WFS-FEM Data Portal" from day one.
- H10 The repository becomes public just before the first deploy, after its history has been searched for anything private and the result put to him.

### What the Posit Connect Cloud documentation says

Read on 30 Nov 2026, page by page, through the session's page fetcher (the pages under <https://docs.posit.co/connect-cloud/>); nothing in this table comes from a search summary. The plans page itself (<https://connect.posit.cloud/plans>) is drawn in the browser and could not be read that way; what it alone holds is marked open.

| Point | 19 Nov 2026 | 30 Nov 2026 | Page |
|---|---|---|---|
| Private repositories | Free: public only, to confirm | Confirmed. Free publishes from public repositories; Basic is the first plan that publishes from private ones | `user/account/plans.html`, `how-to/r/shiny-r.html` |
| Usage limit | 20 active hours a month | Counted in usage credits: credits per hour = CPU cores x 0.75 + memory GB x 0.25. Every plan has a monthly maximum. The limits apply from the first usage period that begins on or after 1 Nov 2026; at the limit the applications do not run, and nothing new is published, until the next period | `user/usage.html` |
| The Free plan's figures | 4 GB, 2 CPU | Open: the credits a month, the memory and the CPU of the Free plan are on the plans page only. Memory is set per application from 1 GB and CPU from 1, up to the plan's limit | `user/manage/content_settings.html` |
| Files written at run time | Whether the folder is writable, to confirm | Kept only while the application runs. At a start or a republish the disk is set back to the repository's files. So the cache ships with the deploy (H3), and a lazy render is never kept | `user/platform/system.html` |
| Idle | Idle sleep; a cold start of 10 to 30 s in one forum report | The worker idle timeout is a setting of the application: 5 s by default, 60 s at most. No cold-start time is given | `user/manage/content_settings.html` |
| Publishing from GitHub | A manifest or an `renv.lock` | Confirmed: `manifest.json` or `renv.lock` beside the primary file, the manifest used when both exist. The branch is chosen at publish. The Posit Connect Cloud GitHub App must be installed. Every push to that branch republishes. Nothing is said of a force-push | `how-to/r/dependencies.html`, `user/publish/github.html`, `user/publish/republish.html`, `user/account/github.html` |
| R | | Versions 4.0.0 to 4.6.0 | `user/platform/r.html` |
| Publishing without GitHub | rsconnect, "recent releases" | rsconnect 1.6.0 and later deploys to Connect Cloud after `connectCloudUser()`; from CI with a client id and secret. An upload is limited to 1 GiB on Free; publishing from GitHub has no such limit. The fallback of section 4 stands | the rsconnect release notes, `user/publish/console-or-terminal.html`, `user/publish/` |
| Who can view | | Free content is public and carries a "Powered by Connect Cloud" badge; access control starts at Enhanced | `user/account/plans.html`, `user/publish/github.html` |
| Custom domain | Enhanced | Enhanced and above | `user/manage/content_settings.html` |
| shinyapps.io | Free accounts migrate from 2027-01-28 | Free accounts are migrated automatically on 28 Jan 2027 | `user/shinyapps-migration.html` |
| Prices | Basic $19, Enhanced $59 a month | Not on the pages read; still unconfirmed | |

### What follows for sections 1 to 11

- **Section 3, item 1.** The public repository is confirmed as a requirement of the Free plan. The other half is open and Holden's: the Free plan's credits a month, memory and CPU, read on the plans page.
- **Section 6.** The first trigger reads "usage credits". Hours a month follow from the credits once the allowance is read: at 1 CPU and 2 GB an hour costs 1.25 credits.
- **Section 4, the idle timeout.** With a timeout of 5 to 60 s, a visit after a short pause can meet a stopped application, so the time the app takes to start counts for every such visit. On this machine (R 4.5.1, the code of `main` at `d6deb1d`, the cache complete) the app answers 3.6 to 3.9 s after R is started, under either preset, and the R process holds 186 MB at rest (three runs each; the README of this folder, step 0). The host's own figures are measured at the first deploy.
- **Section 4, the lazy render.** It still keeps the app from failing for want of a PNG, but on this host what it draws is lost at the next start. The deploy carries the whole cache. The pictures of a chosen region (#19) are drawn under `tempdir()` and were never meant to be kept.
- **Section 2, the sizes.** The cache is 92.0 MB, not about 29 MB: two key folders since the second palette, 61.0 MB in 2,515 files (`b2ab7733`) and 31.0 MB in 1,507 files (`589f2c2b`), as `scripts/prerender.R redtide` reports them on 30 Nov 2026. With the bundle (9.5 MB) and the notes folder (4.1 MB) the deployable folder is about 106 MB; its measured size is recorded when it is first built.
- **Section 4, the packages.** The app imports `shiny`, `bslib`, `jsonlite` and `zip`, and uses `ragg` (the TIFF and JPG exports), `gifski` (the GIF) and `ncdf4` (the NetCDF file of the data downloads) where they are installed. The manifest written in CI names all seven, so the host offers every export.
- **Section 4, the templates.** They predate #2, #3 and #19 and are replaced by what is built and tested: one script that assembles the deployable folder, run on a machine and in CI alike; the preset written into that folder (H9), so the host needs no variable; the workflow's build half run on the pull request, its publish half by hand from `main` only.
- **Docker.** It is not installed on the machine the portal is developed on. The image is built and tried in CI only.

### The order of the work

Steps 0 to 7 with checkpoints A to F, each recorded in the README of this folder. Two pull requests, because a workflow started by hand runs only once its file is on `main`: the first carries sections A to C of the issue and merges before the first deploy; the second carries section D.

| step | what |
|---|---|
| 0 | the state at the start: this section, the baseline, the search of the history |
| 1 | the data-root setting, `WFS_PORTAL_DATA` |
| 2 | the deployable folder (`scripts/build_deploy.R`) and the deploy workflow |
| 3 | the Dockerfile and its check in CI |
| 4 | the landing page as a file, and the Pages workflow |
| 5 | the first deploy: the repository public, the host connected, the `deploy` branch published, the landing page live |
| 6 | the measurements on the host, and the update path |
| 7 | the READMEs, the checklist complete |
