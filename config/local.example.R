# Copy this file to config/local.R (gitignored). Machine-specific paths live here and nowhere else.

# The local clone of RedTideMaps: scripts/fetch_bundle.R copies the bundle from it (and checks
# that it describes the maps beside it). Without this file, or with --github, the fetch downloads
# from GitHub at a pinned commit instead.
redtidemaps_dir <- "C:/Repos/WFS-FEM/RedTideMaps"

# The command that deploys the app, run from the repository root by scripts/update.R --deploy.
# The portal is deployed by the workflow .github/workflows/deploy.yaml, which builds the deployable
# folder from `main` on GitHub and publishes it as the branch `deploy`, the branch the host follows.
# It reads GitHub, not this folder: push the data: commits of an update to `main` first. It needs
# the GitHub CLI signed in with the `workflow` scope.
# deploy_cmd <- "gh workflow run deploy.yaml --ref main"
# Before it runs the command, --deploy compares each bundle and notes folder here with `main` on
# GitHub and refuses when they differ. A command that deploys this folder itself turns that off:
# deploy_checks_remote <- FALSE
