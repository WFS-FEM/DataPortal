test_that("the fixture bundle reads, with its matrix NA off the domain and zero where no row", {
  b <- read_bundle(fixture_dir)
  expect_equal(b$id, "mini_toy")
  expect_equal(nrow(b$cells), 30); expect_equal(nrow(b$months), 12)
  expect_true(all(c("cell", "row", "col", "lon", "lat", "water", "domain", "km2") %in% names(b$cells)))
  expect_equal(sum(b$cells$domain), 20)
  lay <- read_layer(b, "mini")
  expect_equal(dim(lay$values), c(30, 12))
  expect_identical(is.na(lay$values[, 1]), !b$cells$domain)
  expect_equal(sum(lay$values[, "202401"], na.rm = TRUE), 0)
  expect_equal(unname(lay$values[9, "202402"]), 5000)
  expect_equal(lay$n_rows, 5)
  expect_identical(lay$summary$yrmo, b$months$yrmo)
  expect_true(all(b$months$placeholder[3:12])); expect_false(any(b$months$placeholder[1:2]))   # kept by the loader
  expect_equal(nrow(b$samples), 7); expect_equal(b$samples$yrmo[1], "202401")
})

test_that("the fixture's manifest matches its files, so a hand edit without regeneration fails", {
  v <- verify_bundle(fixture_dir)
  expect_true(v$ok); expect_false(v$normalized)
  expect_equal(v$n_files, length(list.files(fixture_dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)))
})

test_that("a tampered copy fails verification and a schema major 2 is refused", {
  tmp <- file.path(tempfile("bundle_"), "mini"); dir.create(tmp, recursive = TRUE)
  for (f in list.files(fixture_dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)) {
    dir.create(dirname(file.path(tmp, f)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(fixture_dir, f), file.path(tmp, f))
  }
  expect_true(verify_bundle(tmp)$ok)
  writeLines(c(readLines(file.path(tmp, "months.csv")), "\"202501\",2025,1,13,\"2025-01\",TRUE"), file.path(tmp, "months.csv"))
  v <- verify_bundle(tmp); expect_false(v$ok); expect_equal(v$mismatched, "months.csv")
  expect_error(read_bundle(tmp), "does not match its manifest")
  meta <- jsonlite::fromJSON(file.path(tmp, "meta.json")); meta$schema_version <- "2.0"
  write_json_lf(meta, file.path(tmp, "meta.json"))
  expect_error(check_schema(tmp), "schema is 2.0")
  unlink(dirname(tmp), recursive = TRUE)
})

test_that("a CRLF copy verifies after normalization, with the flag set", {
  tmp <- file.path(tempfile("bundle_"), "mini"); dir.create(tmp, recursive = TRUE)
  for (f in list.files(fixture_dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)) {
    dir.create(dirname(file.path(tmp, f)), recursive = TRUE, showWarnings = FALSE)
    txt <- readLines(file.path(fixture_dir, f), warn = FALSE)
    con <- file(file.path(tmp, f), open = "wb"); writeLines(txt, con, sep = "\r\n"); close(con)
  }
  v <- verify_bundle(tmp)
  expect_true(v$ok); expect_true(v$normalized)
  unlink(dirname(tmp), recursive = TRUE)
})

test_that("the real red tide bundle, when present, reads as the schema says", {
  skip_if_not(dir.exists(real_bundle), "data/redtide_5min is not fetched")
  b <- read_bundle(real_bundle)
  lay <- read_layer(b, "redtide")
  expect_equal(dim(lay$values), c(5148, 504))
  expect_equal(sum(is.na(lay$values[, 1])), 5148 - 3782)
  expect_identical(is.na(lay$values[, 1]), !b$cells$domain)
  s <- lay$summary
  expect_equal(s$exposure[s$yrmo == "201809"], 310492554.245117, tolerance = 1e-12)
  bands <- t(apply(lay$values, 2, band_counts))
  expect_equal(unname(bands[, 1]), s$n_pos)
  expect_equal(unname(bands[, 2:6]), unname(as.matrix(s[, c("n_le1k", "n_1k_10k", "n_10k_100k", "n_100k_1M", "n_gt1M")])))
  expect_equal(unname(colSums(lay$values, na.rm = TRUE)), s$exposure, tolerance = 1e-12)
  expect_equal(nrow(b$samples), 181411)
})
