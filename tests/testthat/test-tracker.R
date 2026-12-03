test_that("release metadata distinguishes field and participation years", {
  releases <- tracker_releases()
  expect_s3_class(releases, "tbl_df")
  expect_identical(releases$year, 2025L)
  expect_identical(releases$field_start, as.Date("2026-06-16"))
})

test_that("ZIP import and column selection compose with tidyverse verbs", {
  directory <- withr::local_tempdir()
  source <- file.path(directory, "responses.csv")
  writeLines(c("ID,FISHED,HUNTED", "1,1,0", "2,0,1"), source)
  archive <- file.path(directory, "public-use.zip")
  zip::zipr(archive, source)

  data <- get_tracker(path = archive, variables = c(ID, starts_with("FISH")))
  expect_s3_class(data, "tbl_df")
  expect_named(data, c("ID", "FISHED"))
  result <- get_tracker(path = archive) |>
    dplyr::filter(ID == 1) |>
    tidyr::pivot_longer(-ID, names_to = "activity")
  expect_identical(result$activity, c("FISHED", "HUNTED"))
  expect_identical(result$value, c(1, 0))
})

test_that("SPSS labels and user-defined missing codes remain available", {
  path <- withr::local_tempfile(fileext = ".sav")
  source <- tibble::tibble(
    FISH = haven::labelled_spss(
      c(1, 9),
      labels = c(Yes = 1, Skipped = 9),
      na_values = 9,
      label = "Did you fish?"
    )
  )
  haven::write_sav(source, path)
  expect_identical(attr(get_tracker(path = path)$FISH, "na_values"), 9)
  expect_identical(
    load_tracker_variables(path = path),
    tibble::tibble(name = "FISH", label = "Did you fish?", type = "double")
  )
})

test_that("ZIP imports allow a specific member to be selected", {
  directory <- withr::local_tempdir()
  files <- file.path(directory, c("a.csv", "b.csv"))
  writeLines(c("id", "1"), files[[1]])
  writeLines(c("id", "2"), files[[2]])
  archive <- file.path(directory, "public-use.zip")
  zip::zipr(archive, files)

  expect_snapshot(get_tracker(path = archive), error = TRUE)
  expect_identical(get_tracker(path = archive, member = "b.csv")$id, 2)
})

test_that("a failed download tells users how to open a local archive", {
  cache <- withr::local_tempdir()
  local_mocked_bindings(R_user_dir = function(...) cache, .package = "tools")
  local_mocked_bindings(
    download.file = function(...) stop("Simulated network failure."),
    .package = "utils"
  )

  expect_snapshot(get_tracker(), error = TRUE)
})

test_that("an unreadable ZIP identifies the archive and supported formats", {
  archive <- file.path(withr::local_tempdir(), "broken.zip")
  writeLines("not a ZIP", archive)

  expect_snapshot(
    get_tracker(path = archive),
    error = TRUE,
    transform = function(lines) sub(archive, "broken.zip", lines, fixed = TRUE)
  )
})

test_that("a ZIP defaults to the release's listed data file", {
  # NORC ships the same records in several formats. The release table, not
  # the order of files in the archive, decides which one is read by default.
  directory <- withr::local_tempdir()
  default <- tracker_releases()$data_file
  haven::write_sav(
    tibble::tibble(PERSONID = 1),
    file.path(directory, default)
  )
  writeLines(c("PERSONID", "2"), file.path(directory, "aaa-first.csv"))
  archive <- file.path(directory, "public-use.zip")
  zip::zipr(archive, file.path(directory, c("aaa-first.csv", default)))

  expect_identical(as.numeric(get_tracker(path = archive)$PERSONID), 1)
})

test_that("an unsupported year is rejected before any file is read", {
  expect_snapshot(get_tracker(year = 2019, path = "unused.zip"), error = TRUE)
})
