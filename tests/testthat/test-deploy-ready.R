# deploy_ready() (R/fetch.R; issue #10): the deploy builds from `main` on GitHub, so it is refused
# while a bundle or a notes folder here is not what that branch holds. Tested on a small repository
# with its own remote, both under the session's temporary folder.

# git in a folder, quietly; stops the test when a command fails.
g <- function(dir, ...) {
  out <- suppressWarnings(system2(Sys.which("git"), c("-C", shQuote(dir), "-c", "user.name=test", "-c", "user.email=test@example.org",
                                                      "-c", "core.autocrlf=false", "-c", "commit.gpgsign=false", ...), stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0) stop("git ", paste(..., collapse = " "), ": ", paste(out, collapse = "\n"))
  invisible(out)
}
# A repository with data/b1/ and notes/ committed and pushed to main of a bare remote beside it.
repo_with_remote <- function(name) {
  top <- tmp_folder(name)
  remote <- file.path(top, "remote.git"); work <- file.path(top, "work")
  dir.create(remote); dir.create(work)
  g(remote, "init", "--quiet", "--bare", "--initial-branch=main")
  g(work, "init", "--quiet", "--initial-branch=main")
  dir.create(file.path(work, "data", "b1"), recursive = TRUE); dir.create(file.path(work, "notes")); dir.create(file.path(work, "R"))
  writeLines("month,value\n202610,1", file.path(work, "data", "b1", "summary.csv"))
  writeLines("a note", file.path(work, "notes", "202610.md"))
  writeLines("x <- 1", file.path(work, "R", "code.R"))
  g(work, "add", "."); g(work, "commit", "--quiet", "-m", shQuote("first"))
  g(work, "remote", "add", "origin", shQuote(remote)); g(work, "push", "--quiet", "origin", "main")
  work
}
paths <- c("data/b1", "notes")

test_that("a folder that is what the remote branch holds is ready", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_same")
  r <- deploy_ready(work, paths)
  expect_true(r$ok)
  expect_identical(r$ref, "origin/main")
  expect_length(r$reasons, 0); expect_length(r$uncommitted, 0); expect_length(r$differs, 0)
})

test_that("changes that are not committed are named, a changed file and a new one", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_uncommitted")
  writeLines("month,value\n202610,1\n202611,2", file.path(work, "data", "b1", "summary.csv"))
  writeLines("a new note", file.path(work, "notes", "202611.md"))
  r <- deploy_ready(work, paths)
  expect_false(r$ok)
  expect_length(r$uncommitted, 2)
  expect_length(r$differs, 0)
  expect_length(r$reasons, 1)
  expect_match(r$reasons, "2 change(s) not committed", fixed = TRUE)
  expect_match(r$reasons, "data/b1/summary.csv", fixed = TRUE)
  expect_match(r$reasons, "notes/202611.md", fixed = TRUE)
})

test_that("a commit that is not on the remote branch is named, and a push makes the folder ready", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_unpushed")
  writeLines("month,value\n202610,1\n202611,2", file.path(work, "data", "b1", "summary.csv"))
  g(work, "commit", "--quiet", "-am", shQuote("data: a month"))
  r <- deploy_ready(work, paths)
  expect_false(r$ok)
  expect_length(r$uncommitted, 0)
  expect_identical(r$differs, "data/b1/summary.csv")
  expect_match(r$reasons, "1 file(s) differ between this branch and origin/main", fixed = TRUE)
  g(work, "push", "--quiet", "origin", "main")
  expect_true(deploy_ready(work, paths)$ok)
})

test_that("the commit on another branch is not ready until it is merged to main on the remote", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_branch")
  g(work, "checkout", "--quiet", "-b", "update")
  writeLines("a new note", file.path(work, "notes", "202611.md"))
  g(work, "add", "."); g(work, "commit", "--quiet", "-m", shQuote("data: a note")); g(work, "push", "--quiet", "origin", "update")
  r <- deploy_ready(work, paths)
  expect_false(r$ok)
  expect_identical(r$differs, "notes/202611.md")
  g(work, "push", "--quiet", "origin", "update:main")   # the merge, on the remote
  expect_true(deploy_ready(work, paths)$ok)             # read from the remote by the check itself
})

test_that("changes outside the data folders do not stop a deploy", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_code")
  writeLines("x <- 2", file.path(work, "R", "code.R"))
  writeLines("scratch", file.path(work, "scratch.txt"))
  expect_true(deploy_ready(work, paths)$ok)
  g(work, "commit", "--quiet", "-am", shQuote("feat: code"))
  expect_true(deploy_ready(work, paths)$ok)
})

test_that("the remote ahead of this folder is a difference too", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  work <- repo_with_remote("deploy_ready_behind")
  writeLines("a new note", file.path(work, "notes", "202611.md"))
  g(work, "add", "."); g(work, "commit", "--quiet", "-m", shQuote("data: a note")); g(work, "push", "--quiet", "origin", "main")
  g(work, "reset", "--quiet", "--hard", "HEAD~1")
  r <- deploy_ready(work, paths)
  expect_false(r$ok)
  expect_identical(r$differs, "notes/202611.md")
})

test_that("a folder without git, or without the remote, is not ready and says why", {
  skip_if(!nzchar(Sys.which("git")), "git is not installed")
  plain <- tmp_folder("deploy_ready_plain")
  r <- deploy_ready(plain, paths)
  expect_false(r$ok)
  expect_match(r$reasons, "not a git repository", fixed = TRUE)
  work <- repo_with_remote("deploy_ready_noremote")
  r <- deploy_ready(work, paths, remote = "elsewhere")
  expect_false(r$ok)
  expect_match(r$reasons, "could not be read from the remote elsewhere", fixed = TRUE)
  r <- deploy_ready(work, paths, remote = "elsewhere", fetch = FALSE)
  expect_false(r$ok)
  expect_match(r$reasons, "elsewhere/main is not known here", fixed = TRUE)
})
