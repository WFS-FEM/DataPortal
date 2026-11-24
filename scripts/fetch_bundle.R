# Fetch a data bundle into data/<bundle_id>/ at a pinned commit and verify it (R/fetch.R).
#
# Run from the repository root:
#   Rscript scripts/fetch_bundle.R redtide_5min                      # local clone named in config/local.R, else GitHub
#   Rscript scripts/fetch_bundle.R redtide_5min --github             # GitHub, the head of the product's branch
#   Rscript scripts/fetch_bundle.R redtide_5min --github --commit <sha>   # GitHub at a pinned commit (the reproducible path)
#   Rscript scripts/fetch_bundle.R redtide_5min --allow-dirty        # local clone with uncommitted bundle changes
# The commit, the mode and the verification go to data/<bundle_id>/FETCH.json; commit the folder as data:.
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root: Rscript scripts/fetch_bundle.R <bundle_id>", call. = FALSE)
})
args <- commandArgs(TRUE)
if (length(args) == 0 || grepl("^--", args[1])) stop("Usage: Rscript scripts/fetch_bundle.R <bundle_id> [--github] [--commit <sha>] [--allow-dirty]", call. = FALSE)
bundle_id <- args[1]
mode   <- if ("--github" %in% args) "github" else "auto"
commit <- if ("--commit" %in% args) args[which(args == "--commit") + 1] else NULL
source(file.path(.root, "R", "fetch.R"))
out <- fetch_bundle(bundle_id, mode = mode, commit = commit, allow_dirty = "--allow-dirty" %in% args, root = .root)
cat("\nNext: inspect data/", bundle_id, "/FETCH.json and commit the folder (data: ", bundle_id, " from ", out$bundle_id, "@", substr(out$commit, 1, 7), ").\n", sep = "")
