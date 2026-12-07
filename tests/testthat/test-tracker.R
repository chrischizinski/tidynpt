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

test_that("SPSS user-defined missing codes are kept only on request", {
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
  kept <- get_tracker(path = path, reserved = "keep")$FISH
  expect_identical(attr(kept, "na_values"), 9)
  expect_identical(as.numeric(kept), c(1, 9))
  # By default a declared missing code is NA, so it can't enter a mean.
  expect_identical(as.numeric(get_tracker(path = path)$FISH), c(1, NA))
  lifecycle::expect_deprecated(variables <- load_tracker_variables(path = path))
  expect_identical(
    variables,
    tibble::tibble(name = "FISH", label = "Did you fish?", type = "double")
  )
})

# NORC's 2025 file stores nonresponse as an ordinary labelled value rather
# than a declared missing code, so is.na() is FALSE for it and a plain
# mean() counts it as an answer. These columns copy the file's label text.
nonresponse_fixture <- function() {
  nonresponse <- "99 - DON'T KNOW/SKIPPED/REFUSED"
  tibble::tibble(
    USFISH = haven::labelled(
      c(1, 0, 99),
      labels = rlang::set_names(
        c(0, 1, 99),
        c("0 - No", "1 - Yes", nonresponse)
      ),
      label = "Did you fish?"
    ),
    AGE = haven::labelled(
      c(40, 90, 999),
      labels = c(
        "90 years old or older" = 90,
        "999 - DON'T KNOW/SKIPPED/REFUSED" = 999
      )
    ),
    F_SONAR = haven::labelled(
      c(1, 77, 99),
      labels = rlang::set_names(
        c(1, 2, 77, 99),
        c("1 - Yes", "2 - No", "77 - Unsure", "99 - SKIPPED/REFUSED")
      )
    ),
    FWTRIPS = c(99, 3, 5)
  )
}

test_that("labelled nonresponse codes become NA by default", {
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(nonresponse_fixture(), path)
  data <- get_tracker(path = path)

  expect_identical(as.numeric(data$USFISH), c(1, 0, NA))
  expect_identical(mean(data$USFISH, na.rm = TRUE), 0.5)
  expect_identical(as.numeric(data$AGE), c(40, 90, NA))
  expect_identical(as.numeric(data$F_SONAR), c(1, 77, NA))
  # Labels other than nonresponse, and the variable label, are untouched.
  expect_identical(attr(data$USFISH, "labels"), c(No = 0, Yes = 1))
  expect_identical(attr(data$USFISH, "label"), "Did you fish?")
  expect_identical(attr(data$AGE, "labels"), c("90 years old or older" = 90))
  # Unsure is an answer, and 99 trips is a count, not a code.
  expect_identical(as.numeric(data$FWTRIPS), c(99, 3, 5))

  kept <- get_tracker(path = path, reserved = "keep")
  expect_identical(as.numeric(kept$USFISH), c(1, 0, 99))
  expect_identical(as.numeric(kept$AGE), c(40, 90, 999))
})

test_that("nonresponse codes in variable selections and CSV text become NA", {
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(nonresponse_fixture(), path)
  selected <- get_tracker(path = path, variables = c(AGE, FWTRIPS))
  expect_named(selected, c("AGE", "FWTRIPS"))
  expect_identical(as.numeric(selected$AGE), c(40, 90, NA))

  # NORC's CSV writes the label text into each cell.
  csv <- withr::local_tempfile(fileext = ".csv")
  writeLines(
    c("USFISH", "1 - Yes", "99 - DON'T KNOW/SKIPPED/REFUSED"),
    csv
  )
  expect_identical(get_tracker(path = csv)$USFISH, c("1 - Yes", NA))
  expect_identical(
    get_tracker(path = csv, reserved = "keep")$USFISH,
    c("1 - Yes", "99 - DON'T KNOW/SKIPPED/REFUSED")
  )
})

test_that("unlabelled 999 trips become NA, but only in OBSERVE_TRIPS", {
  # NORC stores 999 in OBSERVE_TRIPS without a label. Real counts stop at
  # 365, so 999 would more than double the mean. A 999 in another unlabelled
  # count column is not documented as a code and must survive.
  csv <- withr::local_tempfile(fileext = ".csv")
  readr::write_csv(
    tibble::tibble(OBSERVE_TRIPS = c(3, 999, 365), FWTRIPS = c(1, 2, 999)),
    csv
  )
  data <- get_tracker(path = csv)
  expect_identical(data$OBSERVE_TRIPS, c(3, NA, 365))
  expect_identical(data$FWTRIPS, c(1, 2, 999))
  expect_identical(
    get_tracker(path = csv, names = "lower")$observe_trips,
    c(3, NA, 365)
  )
  expect_identical(
    get_tracker(path = csv, names = "readable")$afh_trips,
    c(3, NA, 365)
  )

  kept <- get_tracker(path = csv, reserved = "keep")
  expect_identical(kept$OBSERVE_TRIPS, c(3, 999, 365))
  expect_identical(
    tracker_reserved_to_na(kept)$OBSERVE_TRIPS,
    c(3, NA, 365)
  )
  # Converting other columns leaves OBSERVE_TRIPS as the user selected.
  expect_identical(
    tracker_reserved_to_na(kept, FWTRIPS)$OBSERVE_TRIPS,
    c(3, 999, 365)
  )
})

test_that("lower-case names change only the names, and selection uses them", {
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(nonresponse_fixture(), path)
  source <- get_tracker(path = path, variables = c(USFISH, AGE))
  lower <- get_tracker(path = path, variables = c(usfish, age), names = "lower")

  # Same values, labels, and nonresponse handling under the new names.
  expect_identical(names(lower), c("usfish", "age"))
  expect_identical(unname(as.list(lower)), unname(as.list(source)))
  # Source names stay the default, so existing code keeps working.
  expect_named(get_tracker(path = path), names(nonresponse_fixture()))
})

test_that("readable names change only the names, and selection uses them", {
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(nonresponse_fixture(), path)
  source <- get_tracker(path = path)
  readable <- get_tracker(path = path, names = "readable")

  expect_named(
    readable,
    c("fish_2025", "age", "fish_sonar", "fish_fresh_trips")
  )
  expect_identical(unname(as.list(readable)), unname(as.list(source)))
  expect_named(
    get_tracker(path = path, variables = c(age, fish_2025), names = "readable"),
    c("age", "fish_2025")
  )
})

test_that("columns without a readable name keep NORC's name and are reported", {
  csv <- withr::local_tempfile(fileext = ".csv")
  readr::write_csv(tibble::tibble(USFISH = 1, MY_FLAG = 2), csv)
  expect_snapshot(data <- get_tracker(path = csv, names = "readable"))
  expect_named(data, c("fish_2025", "MY_FLAG"))

  # A user's column can't silently take over a readable name.
  readr::write_csv(tibble::tibble(USFISH = 1, fish_2025 = 2), csv)
  expect_snapshot(
    suppressWarnings(get_tracker(path = csv, names = "readable")),
    error = TRUE
  )
})

test_that("lower-case names refuse to merge columns that differ by case", {
  path <- withr::local_tempfile(fileext = ".csv")
  readr::write_csv(tibble::tibble(Age = 1, AGE = 2), path)
  expect_snapshot(get_tracker(path = path, names = "lower"), error = TRUE)
  expect_named(get_tracker(path = path), c("Age", "AGE"))
})

test_that("an unknown reserved option is rejected", {
  expect_snapshot(
    get_tracker(path = "unused.zip", reserved = "drop"),
    error = TRUE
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
