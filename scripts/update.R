# The monthly update of the portal, step 2 of the three (README, "Monthly update"): fetch the bundle,
# pre-render what changed, run the tests, and print the commit to make. Step 1 (the RedTideMaps
# pipeline and its data: commit) and step 3 (the deploy) stay outside unless config/local.R names a
# deploy command. Run from the repository root:
#   Rscript scripts/update.R <bundle_id> [--github] [--commit <sha>] [--allow-dirty] [--no-tests] [--deploy]
# Every step runs in its own R process (the scripts as a user would run them); the first failure stops
# the update and leaves the files as that step left them (a failed fetch leaves the previous bundle;
# a failed prerender leaves a partial cache the next run completes).
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root: Rscript scripts/update.R <bundle_id>", call. = FALSE)
})
args <- commandArgs(TRUE)
if (length(args) == 0 || grepl("^--", args[1])) stop("Usage: Rscript scripts/update.R <bundle_id> [--github] [--commit <sha>] [--allow-dirty] [--no-tests] [--deploy]", call. = FALSE)
bundle_id <- args[1]
flag <- function(x) x %in% args
rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
run <- function(what, script_args) {
  cat(sprintf("\n== %s\n", what))
  t0 <- Sys.time()
  status <- system2(rscript, script_args, stdout = "", stderr = "")
  cat(sprintf("   %s: %s in %.0f s\n", what, if (status == 0) "done" else paste("FAILED with status", status), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  if (status != 0) stop(what, " failed; the update stops here", call. = FALSE)
}
setwd(.root)
source(file.path(.root, "R", "product.R")); source(file.path(.root, "config", "products.R"))
def <- find_product_by_bundle(products, bundle_id)
# 1. the bundle
fetch_args <- c(file.path("scripts", "fetch_bundle.R"), bundle_id, if (flag("--github")) "--github",
                if (flag("--commit")) c("--commit", args[which(args == "--commit") + 1]), if (flag("--allow-dirty")) "--allow-dirty")
run("fetch", fetch_args)
elsewhere <- !identical(data_root("."), ".")   # WFS_PORTAL_DATA is set: the bundle and the cache live outside the repository (R/product.R)
fetched <- jsonlite::fromJSON(data_path("data", bundle_id, "FETCH.json"))
# 1b. the notes dataset, when asked (--notes): parse the copies that arrived since the last build (the
#     weekly snapshots), recompile the notes folder and run its quick checks; the dataset's own
#     scripts/rebuild.R, run from the dataset's folder (datasets/<id>/, the parent of the notes folder)
if (flag("--notes")) {
  if (is.null(def$notes)) stop("--notes: the product ", def$id, " names no notes folder", call. = FALSE)
  ds <- file.path(.root, dirname(def$notes))
  cat(sprintf("\n== notes (%s)\n", ds))
  t0 <- Sys.time()
  owd <- setwd(ds)
  status <- system2(rscript, c(file.path("scripts", "rebuild.R"), "--incremental"), stdout = "", stderr = "")
  setwd(owd)
  cat(sprintf("   notes: %s in %.0f s\n", if (status == 0) "done" else paste("FAILED with status", status), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  if (status != 0) stop("the notes rebuild failed; the update stops here", call. = FALSE)
  if (elsewhere) cat(sprintf("   WFS_PORTAL_DATA is set: the rebuild wrote %s in the repository; the app reads %s, so copy the folder there\n",
                             def$notes, file.path(data_root("."), def$notes)))
}
# 2. the cache (the years whose content changed; the stale key folders removed)
run("prerender", c(file.path("scripts", "prerender.R"), def$id, "--prune"))
# 3. the tests
if (!flag("--no-tests")) run("tests", c("-e", shQuote('res <- as.data.frame(testthat::test_dir("tests/testthat", reporter = "summary", stop_on_failure = TRUE)); cat(sum(res$nb), "assertions\n")')))
# 4. what to commit, and the deploy when configured
if (elsewhere) {
  cat(sprintf("\n== commit\n   WFS_PORTAL_DATA is set: the bundle (%s at %s@%s, fetched %s) is under %s, outside the repository; there is no data: commit to make\n",
              bundle_id, fetched$source_repo, substr(fetched$commit, 1, 7), substr(fetched$fetched_at, 1, 10), data_root(".")))
} else {
  cat(sprintf("\n== commit\n   git add data/%s\n   git commit -m \"data: %s at %s@%s (fetched %s)\"\n   git push\n",
              bundle_id, bundle_id, fetched$source_repo, substr(fetched$commit, 1, 7), substr(fetched$fetched_at, 1, 10)))
}
if (flag("--notes")) cat(sprintf("   (and the notes rebuild printed its own data: commit for %s)\n", dirname(def$notes)))
if (flag("--deploy")) {
  local_file <- file.path(.root, "config", "local.R")
  deploy_cmd <- NULL
  if (file.exists(local_file)) { e <- new.env(); sys.source(local_file, envir = e); deploy_cmd <- get0("deploy_cmd", envir = e, inherits = FALSE) }
  if (is.null(deploy_cmd)) stop("--deploy needs deploy_cmd in config/local.R (a shell command run from the repository root)", call. = FALSE)
  cat("\n== deploy\n   ", deploy_cmd, "\n")
  status <- system(deploy_cmd)
  if (status != 0) stop("The deploy command failed with status ", status, call. = FALSE)
}
cat("\nUpdate done.\n")
