# Fetching a data bundle from its producing repository into data/<bundle_id>/ at a pinned commit,
# and verifying a copy against the bundle's own manifest (schema: the SCHEMA.md inside every bundle).
# Used by scripts/fetch_bundle.R and, at startup, by validate_product() (verify_bundle).

# md5 helpers ------------------------------------------------------------------------------------

#' md5 and byte count of each file's content with every carriage return byte removed: the same value
#' on an LF checkout, a CRLF working tree and a raw download (the manifest hashes LF bytes).
md5_lf <- function(files) {
  tmp <- tempfile("md5lf_")
  on.exit(unlink(tmp))
  out <- data.frame(bytes = integer(length(files)), md5 = character(length(files)), stringsAsFactors = FALSE)
  for (i in seq_along(files)) {
    raw <- readBin(files[i], what = "raw", n = file.info(files[i])$size)
    raw <- raw[raw != as.raw(13L)]
    writeBin(raw, tmp)
    out$bytes[i] <- length(raw)
    out$md5[i]   <- unname(tools::md5sum(tmp))
  }
  out
}

#' md5 of a string's ASCII bytes (no separator, no trailing newline).
md5_string <- function(s) {
  tmp <- tempfile("md5s_")
  on.exit(unlink(tmp))
  writeBin(charToRaw(s), tmp)
  unname(tools::md5sum(tmp))
}

#' Write a list as pretty JSON through a binary connection (LF line ends).
write_json_lf <- function(x, file) {
  txt <- jsonlite::toJSON(x, auto_unbox = TRUE, pretty = TRUE, digits = NA, null = "null", na = "null")
  con <- file(file, open = "wb")
  on.exit(close(con))
  writeLines(as.character(txt), con, sep = "\n")
  invisible(file)
}

#' Run git in dir; NULL when git is absent or the command fails.
git_in <- function(dir, ...) {
  git <- Sys.which("git")
  if (!nzchar(git)) return(NULL)
  r <- tryCatch(suppressWarnings(system2(git, c("-C", shQuote(dir), ...), stdout = TRUE, stderr = FALSE)), error = function(e) NULL)
  if (is.null(r) || (!is.null(attr(r, "status")) && attr(r, "status") != 0)) NULL else r
}

# Verification ----------------------------------------------------------------------------------

#' Verify a bundle folder against its manifest.csv.
#' @return list(ok, n_files, bytes, mismatched, missing, extra, normalized): normalized is TRUE when a
#'   file matched only after removing carriage returns (a CRLF copy), which is reported, not fatal.
verify_bundle <- function(dir) {
  mf <- file.path(dir, "manifest.csv")
  if (!file.exists(mf)) stop("No manifest.csv in ", dir, call. = FALSE)
  m <- utils::read.csv(mf, stringsAsFactors = FALSE)
  on_disk <- setdiff(list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE), c("manifest.csv", "FETCH.json"))
  missing <- setdiff(m$file, on_disk); extra <- setdiff(on_disk, m$file)
  present <- m[m$file %in% on_disk, ]
  raw <- unname(tools::md5sum(file.path(dir, present$file)))
  bad <- raw != present$md5
  normalized <- FALSE
  if (any(bad)) {
    lf <- md5_lf(file.path(dir, present$file[bad]))
    fixed <- lf$md5 == present$md5[bad]
    if (any(fixed)) normalized <- TRUE
    bad[bad] <- !fixed
  }
  list(ok = length(missing) == 0 && length(extra) == 0 && !any(bad),
       n_files = nrow(m) + 1L, bytes = sum(m$bytes) + file.info(mf)$size,
       mismatched = present$file[bad], missing = missing, extra = extra, normalized = normalized)
}

#' The schema version of a bundle folder, checked against the major version this code reads.
check_schema <- function(dir, major = 1L, minor = 1L) {
  meta <- jsonlite::fromJSON(file.path(dir, "meta.json"), simplifyVector = TRUE)
  v <- as.integer(strsplit(as.character(meta$schema_version), "[.]")[[1]])
  if (v[1] != major) stop("The bundle's schema is ", meta$schema_version, "; this code reads schema ", major, ".x", call. = FALSE)
  if (length(v) > 1 && v[2] > minor) message("The bundle's schema ", meta$schema_version, " is newer than this code knows (", major, ".", minor, "); unknown files and columns are ignored.")
  meta
}

# The fetch ---------------------------------------------------------------------------------------

#' Fetch a bundle into data/<bundle_id>/ (under the data root: the portal root, or the folder WFS_PORTAL_DATA names).
#' @param bundle_id  the bundle to fetch (the product registry names its source).
#' @param mode       "auto" (local when config/local.R names a clone that holds the bundle, else github), "local", "github".
#' @param commit     a commit sha for github mode (the documented reproducible path); NULL resolves the branch head.
#' @param allow_dirty local mode: accept a bundle folder with uncommitted changes in the clone (recorded as "<sha>-dirty").
#' @param root       the portal root.
#' @return invisible list: bundle_id, dir, commit, mode, n_files, bytes, previous_commit, changes (data.frame of file changes), report (character lines).
fetch_bundle <- function(bundle_id, mode = c("auto", "local", "github"), commit = NULL, allow_dirty = FALSE, root = ".", quiet = FALSE) {
  mode <- match.arg(mode)
  say <- function(...) if (!quiet) message(...)
  env <- new.env()
  source(file.path(root, "R", "product.R"), local = env)
  source(file.path(root, "config", "products.R"), local = env)
  prod <- env$find_product_by_bundle(env$products, bundle_id)
  src <- prod$source
  local_file <- file.path(root, "config", "local.R")
  clone <- NULL
  if (file.exists(local_file)) { lenv <- new.env(); source(local_file, local = lenv); clone <- lenv$redtidemaps_dir }
  data_dir <- env$data_root(root)   # the portal root, or the folder WFS_PORTAL_DATA names (R/product.R)
  dir_dest <- file.path(data_dir, "data", bundle_id)
  dir.create(file.path(data_dir, "data"), showWarnings = FALSE)
  tmp <- file.path(data_dir, "data", paste0(bundle_id, ".fetch_tmp"))
  if (dir.exists(tmp) && unlink(tmp, recursive = TRUE) != 0) stop("Cannot remove ", tmp, call. = FALSE)
  if (mode == "auto") mode <- if (!is.null(clone) && dir.exists(file.path(clone, src$path))) "local" else "github"

  sha <- NULL; ascii_checked <- FALSE
  if (mode == "local") {
    if (is.null(clone) || !dir.exists(clone)) stop("Local mode needs redtidemaps_dir in config/local.R (copy config/local.example.R)", call. = FALSE)
    dir_src <- file.path(clone, src$path)
    if (!dir.exists(dir_src)) stop("No bundle at ", dir_src, call. = FALSE)
    head <- git_in(clone, "rev-parse", "HEAD")
    if (length(head) != 1 || !grepl("^[0-9a-f]{40}$", head)) stop("Cannot read the HEAD commit of ", clone, " (is git installed?)", call. = FALSE)
    dirty <- git_in(clone, "status", "--porcelain", "--", shQuote(src$path))
    if (length(dirty)) {
      if (!allow_dirty) stop("The bundle folder of the clone has uncommitted changes (", length(dirty), " path(s)); commit them in RedTideMaps first, or pass --allow-dirty.", call. = FALSE)
      say("The bundle folder of the clone has uncommitted changes; recording the commit as ", substr(head, 1, 7), "-dirty")
    }
    sha <- if (length(dirty)) paste0(head, "-dirty") else head
    meta_src <- jsonlite::fromJSON(file.path(dir_src, "meta.json"), simplifyVector = TRUE)
    ac <- meta_src$source$ascii_commit
    if (is.character(ac) && grepl("^[0-9a-f]{40}$", ac)) {
      anc <- tryCatch(suppressWarnings(system2(Sys.which("git"), c("-C", shQuote(clone), "merge-base", "--is-ancestor", ac, "HEAD"), stdout = FALSE, stderr = FALSE)), error = function(e) 1L)
      if (!identical(anc, 0L)) stop("The bundle's ascii_commit ", substr(ac, 1, 7), " is not an ancestor of the clone's HEAD ", substr(head, 1, 7), ": the bundle does not belong to this checkout.", call. = FALSE)
    }
    # The staleness guard: the bundle describes the ASCII files beside it in the clone.
    dir_ascii <- file.path(clone, meta_src$source$ascii_dir)
    amd5 <- utils::read.csv(file.path(dir_src, "ascii_md5.csv"), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
    if (dir.exists(dir_ascii) && all(file.exists(file.path(dir_ascii, amd5$file)))) {
      now <- md5_lf(file.path(dir_ascii, amd5$file))
      if (!all(now$md5 == amd5$md5)) stop("The bundle does not describe the ASCII files beside it in the clone (", sum(now$md5 != amd5$md5), " of ", nrow(amd5), " differ): rerun the pipeline's step 9 there first.", call. = FALSE)
      ascii_checked <- TRUE
    } else say("The ASCII files are not all present in the clone; the staleness guard is skipped.")
    dir.create(tmp, recursive = TRUE)
    files <- list.files(dir_src, recursive = TRUE, all.files = TRUE, no.. = TRUE)
    for (f in files) { dir.create(dirname(file.path(tmp, f)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(dir_src, f), file.path(tmp, f)) }
    unlink(file.path(tmp, "FETCH.json"))
  } else {
    if (is.null(commit)) {
      api <- sprintf("https://api.github.com/repos/%s/commits/%s", src$repo, src$branch)
      j <- tryCatch(jsonlite::fromJSON(api), error = function(e) stop("Cannot resolve the head of ", src$repo, "@", src$branch, ": ", conditionMessage(e), call. = FALSE))
      commit <- j$sha
      say("Resolved ", src$repo, "@", src$branch, " to ", substr(commit, 1, 7), " (pass --commit <sha> to pin a fetch)")
    }
    if (!grepl("^[0-9a-f]{7,40}$", commit)) stop("--commit must be a commit sha", call. = FALSE)
    sha <- commit
    base <- sprintf("https://raw.githubusercontent.com/%s/%s/%s", src$repo, commit, src$path)
    dir.create(tmp, recursive = TRUE)
    get <- function(f, tries = 4) {   # raw.githubusercontent.com stalls now and then: retry with a growing pause
      dest <- file.path(tmp, f); url <- paste0(base, "/", f)
      dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
      for (i in seq_len(tries)) {
        ok <- tryCatch(utils::download.file(url, dest, mode = "wb", quiet = TRUE, method = "libcurl") == 0,
                       error = function(e) FALSE, warning = function(w) FALSE)
        if (ok && file.exists(dest) && file.info(dest)$size > 0) return(invisible(TRUE))
        unlink(dest)
        if (i < tries) Sys.sleep(3 * i)
      }
      stop("Download failed after ", tries, " attempts: ", url, call. = FALSE)
    }
    get("manifest.csv")
    m <- utils::read.csv(file.path(tmp, "manifest.csv"), stringsAsFactors = FALSE)
    say("Downloading ", nrow(m), " files from ", src$repo, "@", substr(commit, 1, 7), " ...")
    for (f in m$file) get(f)
  }

  v <- verify_bundle(tmp)
  if (!v$ok) stop("The fetched bundle does not match its manifest: ", length(v$mismatched), " mismatched (", paste(head(v$mismatched, 5), collapse = ", "), "), ",
                  length(v$missing), " missing, ", length(v$extra), " extra file(s).", call. = FALSE)
  if (v$normalized) say("Some files matched the manifest only after removing carriage returns (a CRLF copy); they are kept as fetched.")
  meta <- check_schema(tmp)

  # What changed against the previous copy.
  previous <- NULL; changes <- data.frame(file = character(0), change = character(0), stringsAsFactors = FALSE); months_changed <- character(0)
  if (dir.exists(dir_dest)) {
    pf <- file.path(dir_dest, "FETCH.json")
    if (file.exists(pf)) previous <- jsonlite::fromJSON(pf)$commit
    old <- tryCatch(utils::read.csv(file.path(dir_dest, "manifest.csv"), stringsAsFactors = FALSE), error = function(e) NULL)
    if (!is.null(old)) {
      new <- utils::read.csv(file.path(tmp, "manifest.csv"), stringsAsFactors = FALSE)
      added <- setdiff(new$file, old$file); removed <- setdiff(old$file, new$file)
      common <- intersect(new$file, old$file)
      modified <- common[new$md5[match(common, new$file)] != old$md5[match(common, old$file)]]
      changes <- data.frame(file = c(added, removed, modified),
                            change = c(rep("added", length(added)), rep("removed", length(removed)), rep("modified", length(modified))),
                            stringsAsFactors = FALSE)
      sfile <- "summary/redtide.csv"
      if (sfile %in% modified) {
        so <- utils::read.csv(file.path(dir_dest, sfile), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
        sn <- utils::read.csv(file.path(tmp, sfile), colClasses = c(yrmo = "character"), stringsAsFactors = FALSE)
        ro <- do.call(paste, c(so, sep = "\r")); rn <- do.call(paste, c(sn, sep = "\r"))
        months_changed <- union(sn$yrmo[!(rn %in% ro)], so$yrmo[!(ro %in% rn)])
      }
    }
  }

  # Into place: rename aside, the new folder in, the old one removed.
  old_dir <- paste0(dir_dest, ".old")
  if (dir.exists(old_dir) && unlink(old_dir, recursive = TRUE) != 0) stop("Cannot remove ", old_dir, call. = FALSE)
  if (dir.exists(dir_dest) && !file.rename(dir_dest, old_dir)) stop("Cannot move ", dir_dest, " aside (a file in it may be open)", call. = FALSE)
  if (!file.rename(tmp, dir_dest)) { if (dir.exists(old_dir)) file.rename(old_dir, dir_dest); stop("Cannot rename ", tmp, " to ", dir_dest, "; the previous copy was restored", call. = FALSE) }
  if (dir.exists(old_dir) && unlink(old_dir, recursive = TRUE) != 0) warning("The previous copy could not be deleted; remove ", old_dir, " by hand.", call. = FALSE)

  fetch <- list(bundle_id = bundle_id, source_repo = src$repo, source_path = src$path, source_branch = src$branch,
                commit = sha, mode = mode, fetched_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
                n_files = v$n_files, bytes = v$bytes, md5_ok = TRUE, schema_version = meta$schema_version,
                ascii_commit = meta$source$ascii_commit, ascii_md5_checked = ascii_checked, previous_commit = previous)
  write_json_lf(fetch, file.path(dir_dest, "FETCH.json"))

  report <- c(sprintf("Fetched %s from %s@%s (%s mode): %d files, %.2f MB, schema %s, manifest verified%s.",
                      bundle_id, src$repo, substr(sha, 1, 7), mode, v$n_files, v$bytes / 1e6, meta$schema_version,
                      if (ascii_checked) ", ASCII md5 guard verified" else ""),
              sprintf("Maps built %s by %s of the %s run; ASCII commit %s%s; FWC samples through %s; months %s to %s (last with data %s).",
                      substr(meta$build$built_at, 1, 10), meta$build$writer, meta$build$mode, substr(meta$source$ascii_commit, 1, 7),
                      if (isTRUE(meta$source$ascii_dirty)) " (uncommitted at build time)" else "",
                      if (is.null(meta$samples)) "n/a" else meta$samples$date_to, meta$months$first, meta$months$last, meta$months$last_data))
  if (!is.null(previous)) report <- c(report, sprintf("Previous copy: %s. Changes: %d added, %d removed, %d modified%s.", substr(previous, 1, 7),
                                                      sum(changes$change == "added"), sum(changes$change == "removed"), sum(changes$change == "modified"),
                                                      if (length(months_changed)) paste0("; summary rows changed in ", length(months_changed), " month(s): ", paste(sort(months_changed), collapse = ", ")) else ""))
  if (!quiet) message(paste(report, collapse = "\n"))
  invisible(list(bundle_id = bundle_id, dir = dir_dest, commit = sha, mode = mode, n_files = v$n_files, bytes = v$bytes,
                 previous_commit = previous, changes = changes, months_changed = months_changed, report = report))
}

# Before a deploy ---------------------------------------------------------------------------------

#' Whether a deploy that builds from the remote branch would publish what this folder holds (issue #10).
#' The deploy workflow builds from `main` on GitHub, not from this folder: data that is not committed,
#' or committed and not yet on that branch, would be left out and the old data published again.
#' @param root   the repository's folder
#' @param paths  the folders to compare, relative to root (each product's bundle and notes folder)
#' @param fetch  read the branch from the remote first (FALSE compares with what was last read)
#' @return list(ok, ref, uncommitted, differs, reasons): uncommitted are the `git status` lines under
#'   paths; differs the files under paths that are not the same in HEAD and on the remote branch;
#'   reasons the sentences to print, empty when ok.
deploy_ready <- function(root, paths, remote = "origin", branch = "main", fetch = TRUE) {
  ref <- paste0(remote, "/", branch)
  no <- function(why) list(ok = FALSE, ref = ref, uncommitted = character(0), differs = character(0), reasons = why)
  if (is.null(git_in(root, "rev-parse", "--git-dir"))) return(no("git is absent, or this folder is not a git repository, so what is on GitHub cannot be compared"))
  if (fetch && is.null(git_in(root, "fetch", "--quiet", remote, branch))) return(no(sprintf("the branch %s could not be read from the remote %s", branch, remote)))
  if (is.null(git_in(root, "rev-parse", "--verify", "--quiet", ref))) return(no(sprintf("%s is not known here (git fetch %s %s)", ref, remote, branch)))
  quoted <- shQuote(paths)
  uncommitted <- git_in(root, "status", "--porcelain", "--", quoted)
  differs <- git_in(root, "diff", "--name-only", ref, "HEAD", "--", quoted)
  if (is.null(uncommitted) || is.null(differs)) return(no("git could not compare this folder with the remote branch"))
  some <- function(x) paste0(paste(utils::head(x, 5), collapse = ", "), if (length(x) > 5) sprintf(" and %d more", length(x) - 5) else "")
  reasons <- c(if (length(uncommitted)) sprintf("%d change(s) not committed: %s", length(uncommitted), some(trimws(uncommitted))),
               if (length(differs)) sprintf("%d file(s) differ between this branch and %s (not pushed or not merged yet, or %s is ahead): %s", length(differs), ref, ref, some(differs)))
  list(ok = length(reasons) == 0, ref = ref, uncommitted = uncommitted, differs = differs, reasons = as.character(reasons))
}
