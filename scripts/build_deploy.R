# Build the deployable folder of the portal (issue #10): what a host needs to run the app, and nothing
# else. The folder is the app: app.R, R/, config/, www/, DESCRIPTION, ATTRIBUTION.md and LICENSE; the
# bundles and the notes folders of the products the preset enables; the pre-rendered cache of their
# current keys, complete, since a host keeps nothing the app writes; config/active.R, which names the
# preset, so the host needs no setting; DEPLOY.json, which says what was built from which commit; and
# manifest.json (rsconnect::writeManifest()), which names the packages for a host that deploys from git.
# It leaves out the stored texts and the checks of the reports dataset, docs/, tests/, the scripts,
# the machine's own config/local.R and config/active.R, and the cache folders of older keys.
# The deploy workflow (.github/workflows/deploy.yaml) runs this script and publishes the folder as the
# `deploy` branch; run here, it gives the same folder to look at: shiny::runApp("<out_dir>").
# Run from the repository root:
#   Rscript scripts/build_deploy.R <out_dir> [--preset <file>] [--no-prerender] [--no-manifest]
#   <out_dir>        a folder outside the repository that does not exist yet, or is empty
#   --preset         the preset the deployed app opens with (default config/portal.R, the "WFS-FEM Data Portal")
#   --no-prerender   take the cache as it is (the build stops when a panel of a month is missing)
#   --no-manifest    do not write manifest.json (rsconnect is not needed then)
.root <- local({
  if (file.exists("DESCRIPTION") && file.exists("app.R")) return(normalizePath(getwd(), winslash = "/"))
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(f) == 1) return(normalizePath(file.path(dirname(f), ".."), winslash = "/"))
  stop("Run from the repository root: Rscript scripts/build_deploy.R <out_dir>", call. = FALSE)
})
usage <- "Usage: Rscript scripts/build_deploy.R <out_dir> [--preset <file>] [--no-prerender] [--no-manifest]"
args <- commandArgs(TRUE)
if (length(args) == 0 || grepl("^--", args[1])) stop(usage, call. = FALSE)
flag <- function(x) x %in% args
preset <- if (flag("--preset")) args[which(args == "--preset") + 1] else "config/portal.R"
known <- c("--preset", "--no-prerender", "--no-manifest")
extra <- setdiff(args[-1], c(known, preset))
if (length(extra)) stop("Not understood: ", paste(extra, collapse = " "), "\n", usage, call. = FALSE)
out <- if (grepl("^(/|[A-Za-z]:[/\\\\])", args[1])) args[1] else file.path(getwd(), args[1])   # a relative folder is relative to where the script was started
setwd(.root)
if (is.na(preset) || !grepl("^config/[A-Za-z0-9_]+[.]R$", preset) || !file.exists(preset) || preset %in% c("config/local.R", "config/active.R", "config/products.R") || grepl("[.]example[.]R$", preset))
  stop("--preset names a preset file of config/ (config/portal.R or config/redtide.R), not: ", preset, call. = FALSE)

# the folder to build: outside the repository, absent or empty
out <- normalizePath(out, winslash = "/", mustWork = FALSE)
inside <- function(path, dir) identical(path, dir) || startsWith(path, paste0(sub("/$", "", dir), "/"))
if (inside(out, .root) || inside(.root, out)) stop("The deployable folder is built outside the repository, not at ", out, call. = FALSE)
if (dir.exists(out) && length(list.files(out, all.files = TRUE, no.. = TRUE))) stop("The folder is not empty: ", out, call. = FALSE)
if (file.exists(out) && !dir.exists(out)) stop("Not a folder: ", out, call. = FALSE)

t_all <- Sys.time()
say <- function(...) cat(sprintf(...), "\n", sep = "")
for (f in sort(list.files(file.path(.root, "R"), pattern = "[.]R$", full.names = TRUE))) source(f)
check_packages(optional = character(0), asked = character(0))
source(file.path(.root, "config", "products.R"))
site_env <- new.env(); sys.source(file.path(.root, preset), envir = site_env)
site <- get0("site", envir = site_env, inherits = FALSE)
if (!is.list(site) || !length(site$products)) stop("The preset ", preset, " must define the list `site` with its products", call. = FALSE)
unknown <- setdiff(site$products, names(products))
if (length(unknown)) stop("The preset ", preset, " enables product(s) that config/products.R does not define: ", paste(unknown, collapse = ", "), call. = FALSE)
defs <- products[site$products]
data_dir <- data_root(.root)   # where the bundles, the cache and the notes folders are read from (WFS_PORTAL_DATA, else the repository)
say("Building %s from %s; preset %s (\"%s\"); products: %s", out, .root, preset, site$title, paste(site$products, collapse = ", "))

# 1. the cache of every enabled product, brought up to date by the script a user runs
rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
if (!flag("--no-prerender")) for (id in site$products) {
  say("\n== prerender %s", id)
  status <- system2(rscript, c(shQuote(file.path("scripts", "prerender.R")), id), stdout = "", stderr = "")
  if (status != 0) stop("The pre-render of ", id, " failed with status ", status, call. = FALSE)
}

# 2. the products as the app will build them, and the cache complete: every panel of every viewer month,
#    the series and the fixed images, in every palette (a host keeps no picture the app draws)
built <- lapply(defs, function(def) make_product(def, read_bundle(file.path(data_dir, "data", def$bundle)), root = .root))
cache_folders <- character(0); cache_report <- list()
for (p in built) for (nm in palette_names(p)) {
  pv <- with_palette(p, nm); dir <- cache_dir(pv, .root)
  need <- c(file.path(dir, c("manifest.csv", "cache_info.json")),
            unlist(lapply(cache_kinds(pv), function(k) cache_file(pv, k, pv$viewer_months, .root))),
            if ("thumb" %in% cache_kinds(pv)) cache_file(pv, "thumb", "none", .root),
            if ("main" %in% cache_kinds(pv)) file.path(dir, "map_geometry.json"),
            if (!is.null(pv$style$series) && "series" %in% pv$panels && !is_alt_palette(pv))
              c(file.path(dir, "series_geometry.json"), vapply(names(pv$style$series$metrics), function(m) series_file(pv, m, .root), character(1))))
  missing <- need[!file.exists(need)]
  if (length(missing)) stop(sprintf("The cache of %s (palette %s, key %s) lacks %d of %d files, the first: %s\nRun without --no-prerender, or: Rscript scripts/prerender.R %s",
                                    p$id, nm, pv$key, length(missing), length(need), missing[1], p$id), call. = FALSE)
  info <- jsonlite::fromJSON(file.path(dir, "cache_info.json"))
  cache_folders <- c(cache_folders, dir)
  cache_report[[length(cache_report) + 1]] <- list(product = p$id, palette = nm, key = pv$key, renderer = info$renderer, plot_version = info$plot_version,
                                                   viewer_months = length(pv$viewer_months))
}

# 3. the copy
copy_files <- function(from_dir, rel, to_dir) {
  to <- file.path(to_dir, rel)
  for (d in unique(dirname(to))) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  ok <- file.copy(file.path(from_dir, rel), to, copy.date = TRUE)
  if (!all(ok)) stop("Could not copy ", sum(!ok), " file(s), the first: ", file.path(from_dir, rel[!ok][1]), call. = FALSE)
  invisible(length(rel))
}
copy_tree <- function(from_dir, to_dir, keep = function(rel) rep(TRUE, length(rel))) {
  if (!dir.exists(from_dir)) stop("Missing folder: ", from_dir, call. = FALSE)
  rel <- list.files(from_dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)   # with the files whose names begin with a dot: a bundle's manifest lists its .gitattributes
  copy_files(from_dir, rel[keep(rel)], to_dir)
}
dir.create(out, recursive = TRUE, showWarnings = FALSE)
say("\n== copy")
top <- c("app.R", "DESCRIPTION", "ATTRIBUTION.md", "LICENSE")
copy_files(.root, top, out)
copy_tree(file.path(.root, "R"), file.path(out, "R"), function(rel) grepl("^[^/]+[.]R$", rel))
copy_tree(file.path(.root, "www"), file.path(out, "www"), function(rel) !grepl("[.]html$", rel))                 # a driver page of a local browser check is not the app's
copy_tree(file.path(.root, "config"), file.path(out, "config"), function(rel) !(rel %in% c("local.R", "active.R")))   # the machine's own settings stay here
for (def in defs) {
  copy_tree(file.path(data_dir, "data", def$bundle), file.path(out, "data", def$bundle))
  if (!is.null(def$notes) && "notes" %in% def$panels) copy_tree(file.path(data_dir, def$notes), file.path(out, def$notes))
}
for (dir in cache_folders) copy_tree(dir, file.path(out, "cache", basename(dirname(dir)), basename(dir)))

# 4. the preset the deployed app opens with: app.R reads config/active.R when WFS_PORTAL_CONFIG is not set
write_lines_lf(c("# Written by scripts/build_deploy.R: the preset of this deployed copy (app.R reads this file when the",
                 "# environment variable WFS_PORTAL_CONFIG is not set, so the host needs no setting).",
                 sprintf("source(\"%s\", local = TRUE)", preset)), file.path(out, "config", "active.R"))

# 5. what was built: DEPLOY.json
git <- function(...) tryCatch(suppressWarnings(system2("git", c("-C", shQuote(.root), ...), stdout = TRUE, stderr = FALSE)), error = function(e) character(0))
commit <- git("rev-parse", "HEAD"); commit <- if (length(commit) == 1 && grepl("^[0-9a-f]{40}$", commit)) commit else NA_character_
sources <- c(top, "R", "www", "config", if (identical(data_dir, .root)) c("data", unlist(lapply(defs, function(d) d$notes))))   # what the folder is copied from, where git tracks it
dirty <- if (is.na(commit)) NA else length(git("status", "--porcelain", "--", sources)) > 0
bundles <- lapply(built, function(p) list(bundle = p$bundle_id, schema = p$source$schema_version, source = p$origin$repo, commit = p$source$fetched_commit,
                                          fetched_at = p$source$fetched_at, notes = p$source$notes_id, notes_built_at = p$source$notes_built_at,
                                          months = c(p$viewer_months[1], p$viewer_months[length(p$viewer_months)])))
write_json_lf(list(built_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), commit = commit, uncommitted_changes = dirty,
                   preset = preset, title = site$title, products = as.list(unname(site$products)), bundles = unname(bundles), cache = cache_report,
                   r_version = paste(R.version$major, R.version$minor, sep = "."), platform = R.version$platform),
              file.path(out, "DEPLOY.json"))

# 6. the manifest of a host that deploys from git: the packages the app uses, as installed here
need_pkgs <- c("shiny", "bslib", "jsonlite", "zip", "ragg", "gifski", "ncdf4")   # the four the app imports, and the three behind the exports it offers when they are installed
manifest_pkgs <- NULL
if (!flag("--no-manifest")) {
  say("\n== manifest")
  if (!requireNamespace("rsconnect", quietly = TRUE)) stop("manifest.json needs the package rsconnect (or run with --no-manifest)", call. = FALSE)
  absent <- need_pkgs[!nzchar(vapply(need_pkgs, function(p) system.file(package = p), character(1)))]
  if (length(absent)) stop("The manifest must name ", paste(need_pkgs, collapse = ", "), "; not installed here: ", paste(absent, collapse = ", "), call. = FALSE)
  rsconnect::writeManifest(appDir = out, quiet = TRUE)
  mf <- file.path(out, "manifest.json")
  m <- jsonlite::fromJSON(mf, simplifyVector = FALSE)
  # The manifest must list the folder's files and no other: a host that deploys from git takes the
  # files it lists. rsconnect lists what its own temporary copy of the folder holds, and renv writes a
  # .Rbuildignore into that copy (the folder has a DESCRIPTION); such an entry is taken out, and the
  # file written again is checked to say the same as rsconnect's in everything else.
  in_folder <- setdiff(list.files(out, recursive = TRUE, all.files = TRUE, no.. = TRUE), "manifest.json")
  unlisted <- setdiff(in_folder, names(m$files))
  if (length(unlisted)) stop("manifest.json does not list ", length(unlisted), " file(s) of the folder, the first: ", unlisted[1], call. = FALSE)
  ghost <- setdiff(names(m$files), in_folder)
  if (length(ghost)) {
    m$files[ghost] <- NULL
    con <- file(mf, open = "wb"); writeLines(as.character(jsonlite::toJSON(m, auto_unbox = TRUE, pretty = TRUE, digits = NA, null = "null")), con, sep = "\n"); close(con)
    if (!identical(jsonlite::fromJSON(mf, simplifyVector = FALSE), m)) stop("manifest.json, written again without ", paste(ghost, collapse = ", "), ", no longer says what rsconnect wrote", call. = FALSE)
    say("manifest.json: the entry of %s taken out (not a file of the folder)", paste(ghost, collapse = ", "))
  }
  manifest_pkgs <- names(m$packages)
  lacking <- setdiff(need_pkgs, manifest_pkgs)
  if (length(lacking)) stop("manifest.json does not name: ", paste(lacking, collapse = ", "), call. = FALSE)
  if (!identical(m$metadata$appmode, "shiny")) stop("manifest.json is not of a Shiny application (appmode ", m$metadata$appmode, ")", call. = FALSE)
  # The host downloads each package from the address the manifest gives for it. A package installed
  # here through a pak reference such as any::ragg is written with the repository's name ("RSPM") in
  # the place of its address, and the host then cannot fetch it (the first publish on Connect Cloud
  # stopped there, 30 Nov 2026: 'Get "RSPM/src/contrib/...": unsupported protocol scheme').
  repo_of <- vapply(m$packages, function(x) if (is.character(x$Repository) && length(x$Repository) == 1) x$Repository else NA_character_, character(1))
  no_address <- names(repo_of)[is.na(repo_of) | !grepl("^https?://", repo_of)]
  if (length(no_address)) stop("manifest.json gives no address a host can download from for: ",
                               paste(sprintf("%s (Repository \"%s\")", no_address, repo_of[no_address]), collapse = ", "),
                               "; install these from a repository by their plain names (not any::<name>) and build again", call. = FALSE)
  say("manifest.json: every package has the address of a repository (%s)", paste(sort(unique(repo_of)), collapse = ", "))
  not_app <- intersect(manifest_pkgs, c("testthat", "png", "pdftools", "rsconnect", "renv"))
  say("manifest.json: R %s, %d packages, %d files listed; names %s%s", m$platform, length(manifest_pkgs), length(m$files), paste(need_pkgs, collapse = ", "),
      if (length(not_app)) paste0("; ALSO names packages the app does not use: ", paste(not_app, collapse = ", ")) else "; none of testthat, png, pdftools, rsconnect, renv")
}

# 7. the folder checked: what must be there, what must not, and its size
files <- list.files(out, recursive = TRUE, all.files = TRUE, no.. = TRUE)
parts <- strsplit(files, "/", fixed = TRUE)
banned <- vapply(parts, function(x) any(x %in% c("raw", "checks", "docs", "tests", "hoard", "scripts", ".git", ".github", "rsconnect")), logical(1)) |
  files %in% c("config/local.R") | grepl("[.](Rproj|html|Rhistory|RData)$", files)
if (any(banned)) stop("The folder holds what a deploy must not: ", paste(utils::head(files[banned], 5), collapse = ", "), call. = FALSE)
must <- c("app.R", "DESCRIPTION", "ATTRIBUTION.md", "LICENSE", "DEPLOY.json", "config/active.R", "config/products.R", preset, if (!flag("--no-manifest")) "manifest.json",
          unlist(lapply(defs, function(d) c(file.path("data", d$bundle, "meta.json"), if (!is.null(d$notes) && "notes" %in% d$panels) file.path(d$notes, "meta.json")))))
if (!all(must %in% files)) stop("The folder lacks: ", paste(setdiff(must, files), collapse = ", "), call. = FALSE)
bytes <- file.info(file.path(out, files))$size
first <- vapply(parts, function(x) if (length(x) > 1) paste0(x[1], "/") else x[1], character(1))
tab <- data.frame(entry = names(table(first)), files = as.integer(table(first)), mb = round(as.numeric(tapply(bytes, first, sum)[names(table(first))]) / 1024^2, 2))
say("\n== %s", out)
for (i in seq_len(nrow(tab))) say("  %-18s %5d files %8.2f MB", tab$entry[i], tab$files[i], tab$mb[i])
say("  %-18s %5d files %8.2f MB", "total", length(files), sum(bytes) / 1024^2)
say("commit %s%s; cache keys %s (%s); built in %.0f s", if (is.na(commit)) "unknown" else substr(commit, 1, 7), if (isTRUE(dirty)) " with uncommitted changes" else "",
    paste(vapply(cache_report, function(x) x$key, character(1)), collapse = ", "), paste(unique(vapply(cache_report, function(x) x$renderer, character(1))), collapse = ", "),
    as.numeric(difftime(Sys.time(), t_all, units = "secs")))
