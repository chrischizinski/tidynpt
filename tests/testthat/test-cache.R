# These tests stand in a small ZIP for the official archive. A mocked release
# table carries that ZIP's checksum, and a mocked download copies it into
# place, so no network access is needed.
local_release_archive <- function(env = parent.frame()) {
  directory <- withr::local_tempdir(.local_envir = env)
  source <- file.path(directory, "responses.csv")
  writeLines(c("PERSONID", "1"), source)
  archive <- file.path(directory, "official.zip")
  zip::zipr(archive, source)

  cache <- withr::local_tempdir(.local_envir = env)
  local_mocked_bindings(
    R_user_dir = function(...) cache,
    .package = "tools",
    .env = env
  )
  release <- tracker_releases()
  release$archive_url <- "https://example.org/archive.zip"
  release$archive_md5 <- unname(tools::md5sum(archive))
  release$data_file <- "responses.csv"
  local_mocked_bindings(tracker_releases = function() release, .env = env)

  list(archive = archive, cached = file.path(cache, "archive.zip"))
}

test_that("a damaged cached archive is replaced with a verified download", {
  fixture <- local_release_archive()
  writeLines("truncated", fixture$cached)
  downloads <- 0L
  local_mocked_bindings(
    download.file = function(url, destfile, ...) {
      downloads <<- downloads + 1L
      file.copy(fixture$archive, destfile, overwrite = TRUE)
      0L
    },
    .package = "utils"
  )

  expect_message(data <- get_tracker(), "doesn't match")
  expect_identical(downloads, 1L)
  expect_identical(data$PERSONID, 1)
  expect_identical(
    tools::md5sum(fixture$cached)[[1]],
    tools::md5sum(fixture$archive)[[1]]
  )
})

test_that("a verified cached archive is reused without downloading", {
  fixture <- local_release_archive()
  file.copy(fixture$archive, fixture$cached)
  local_mocked_bindings(
    download.file = function(...) stop("Should not download."),
    .package = "utils"
  )

  expect_identical(get_tracker()$PERSONID, 1)
})

test_that("a download that doesn't match the release is never cached", {
  # Caching an unverified file would make every later estimate silently
  # depend on it.
  fixture <- local_release_archive()
  local_mocked_bindings(
    download.file = function(url, destfile, ...) {
      writeLines("not the release", destfile)
      0L
    },
    .package = "utils"
  )

  expect_snapshot(get_tracker(), error = TRUE)
  expect_false(file.exists(fixture$cached))
})

test_that("clearing the cache removes downloaded archives", {
  fixture <- local_release_archive()
  file.copy(fixture$archive, fixture$cached)

  expect_message(removed <- tracker_clear_cache(), "Removed 1 cached file")
  expect_identical(basename(removed), "archive.zip")
  expect_false(file.exists(fixture$cached))
})
