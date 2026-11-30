# The line the app prints at its start for a host's log (R/runtime.R; issue #10): R, the renderer,
# the font, whether the cache's folder can be written to, and whether a thumbnail drawn now is the
# cached file. It is one line, it compares with the cache it is given, it leaves the cache as it
# was, and nothing in it can stop the app.

test_that("the runtime line says a thumbnail drawn now is the cached file, and leaves the cache as it was", {
  p <- mini_product(); root <- tmp_folder("runtime_cache")
  prerender_product(p, root = root, quiet = TRUE)
  files <- function() { f <- list.files(root, recursive = TRUE, full.names = TRUE); setNames(unname(tools::md5sum(f)), f) }
  before <- files()
  l <- runtime_line(list(mini = p), root = root)
  expect_type(l, "character"); expect_length(l, 1); expect_false(grepl("\n", l))
  expect_match(l, "^runtime: R [0-9]+[.][0-9.]+ on ")
  expect_match(l, "the cache's folder can be written to: yes", fixed = TRUE)
  m <- p$viewer_months[length(p$viewer_months)]
  expect_match(l, sprintf("the thumb of %s drawn now is the cached file", m), fixed = TRUE)
  expect_match(l, "this line took [0-9.]+ s$")
  expect_false(grepl("unknown (", l, fixed = TRUE))
  expect_identical(files(), before)
})

test_that("a cached thumbnail that is not what this machine draws is named", {
  p <- mini_product(); root <- tmp_folder("runtime_other")
  prerender_product(p, root = root, quiet = TRUE)
  m <- p$viewer_months[length(p$viewer_months)]
  other <- p$viewer_months[1]
  file.copy(cache_file(p, "thumb", other, root), cache_file(p, "thumb", m, root), overwrite = TRUE)
  expect_match(runtime_line(list(mini = p), root = root), sprintf("the thumb of %s drawn now is NOT the cached file", m), fixed = TRUE)
})

test_that("with no cache the line says so, and a part that fails reads unknown without stopping", {
  p <- mini_product(); root <- tmp_folder("runtime_none")
  l <- runtime_line(list(mini = p), root = root)
  expect_match(l, "the cache's folder can be written to: no", fixed = TRUE)
  expect_match(l, "is not in the cache to compare", fixed = TRUE)
  expect_false(dir.exists(file.path(root, p$cache)))
  q <- p; q$viewer_months <- character(0)
  l <- runtime_line(list(mini = q), root = root)
  expect_length(l, 1); expect_match(l, "unknown (", fixed = TRUE); expect_match(l, "^runtime: R ")
})
