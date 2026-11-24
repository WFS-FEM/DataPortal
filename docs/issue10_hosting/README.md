# Issue #10: hosting and deployment

Where the portal is hosted and how it is deployed: start on the Free plan of Posit Connect Cloud, built so the app can move without code changes, and move to a dedicated host (UF PubApps first) only when a stated trigger is met. Issue [#10](https://github.com/WFS-FEM/WFS-Portal/issues/10), branch `10-hosting`, November 2026. The plan, with the decisions, the options compared and the sources, is `issue10-hosting-plan.md`; the verification items are in `checklist.md`.

The conventions of the docs folders apply: one folder per issue with the plan and the checklist. One difference from #1 and #5: the prices and plan limits in the plan were read from search-result summaries of the vendor pages, not from the pages opened in full, and the plan's section 10 lists what must be confirmed before money or dates are committed.

## Status (19 Nov 2026)

The decision is made and documented. Nothing is built or deployed. The build and the first deploy (sections C and D of the issue) wait until #2 (exports) merges, because the exports add run-time rendering that the host must carry. The repository name is decided in #11 before the landing page or the first deploy.

## Steps

| step | what | evidence | commits |
|---|---|---|---|
| H0 | the decision: options compared (Posit Connect Cloud, UF PubApps, Jetstream2, a cloud VM, NOAA Fisheries Connect, shinyapps.io, Shinylive, others), staged plan agreed | `issue10-hosting-plan.md`; first written in RedTideMaps `docs/hosting/` (commit `4ab757b`) | this folder |
| H1 | section A of the issue: plan terms, repository visibility, attribution, account ownership, the HiPerGator question | | |
| H2 | the repository name (#11) | `DataPortal`, decided 23 Nov 2026 and renamed on GitHub 24 Nov 2026; the app's public name "WFS-FEM Data Portal" (`docs/issue11_repository-name/`) | the branch of #11 |
| H3 | section C: the deploy workflow and the `deploy` branch, the Dockerfile with its CI smoke test, the data-root setting, the landing page | | |
| H4 | section D: the first deploy, cold start and memory measured with the exports, one monthly update on the new path | | |

## Files

| file | what |
|---|---|
| `issue10-hosting-plan.md` | the plan agreed on 19 Nov 2026: the decisions H1 to H6, the stages, the deploy path, the portability pieces, the untested templates, the move triggers, the options, the sources |
| `checklist.md` | the verification items with their results |

## Related

- RedTideMaps #23, decision D1 (hosting deferred) and the open cache question, both resolved by this plan.
- #2 (exports): merges before H3.
- #11 (repository name): decided before H3.
- #3 (data portal): its downloads follow the layout of the plan's section 5.
