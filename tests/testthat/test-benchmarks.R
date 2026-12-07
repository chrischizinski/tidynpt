# These tests check the package's central claim: estimates from the official
# public-use archive reproduce NORC's published 2025 fishing totals (report
# p. 5, "Fishing: Overall Participation"). The archive is about 21 MB and is
# not distributed with the package, so the tests run only when
# TIDYNPT_ARCHIVE points to a local copy of NORC_TRACKER_PUF_2026.zip.

local_archive <- function() {
  path <- Sys.getenv("TIDYNPT_ARCHIVE")
  skip_if(!nzchar(path), "TIDYNPT_ARCHIVE is not set.")
  skip_if_not(file.exists(path), "TIDYNPT_ARCHIVE does not point to a file.")
  path
}

benchmark_columns <- function(path, member = NULL) {
  get_tracker(
    path = path,
    member = member,
    variables = c(PERSONID, AGE, PERWGT, USFISH, FISHFIRST25)
  )
}

test_that("estimates reproduce NORC's published 2025 fishing totals", {
  skip_on_cran()
  people <- benchmark_columns(local_archive())

  # NORC reports totals rounded to the nearest thousand.
  published <- function(...) round(estimate_tracker(people, ...)$estimate, -3)
  expect_identical(published(), 50392000)
  expect_identical(published(min_age = 16), 41175000)
  expect_identical(published(measure = "first_time"), 8359000)

  lower <- get_tracker(
    path = local_archive(),
    variables = c(personid, age, perwgt, usfish, fishfirst25, school),
    names = "lower"
  )
  expect_identical(round(estimate_tracker(lower)$estimate, -3), 50392000)

  # Every column in the file has a readable name, so none is left unnamed.
  readable <- expect_no_warning(get_tracker(
    path = local_archive(),
    names = "readable"
  ))
  expect_identical(
    round(estimate_tracker(readable)$estimate, -3),
    50392000
  )
  expect_identical(
    names(attr(readable$education, "labels"))[[4]],
    "Vocational or technical school or some college credit, but no degree"
  )
  # Workbook label completion must still find the lower-case columns.
  expect_identical(
    names(attr(lower$school, "labels"))[[4]],
    "Vocational or technical school or some college credit, but no degree"
  )
})

test_that("each statistical file format gives the same estimate", {
  skip_on_cran()
  path <- local_archive()
  spss <- estimate_tracker(benchmark_columns(path))$estimate

  # The default SPSS file must not be the only format that reproduces NORC.
  for (member in c(
    "NORC_TRACKER_PUF_2026.dta",
    "NORC_TRACKER_PUF_2026.sas7bdat"
  )) {
    expect_equal(
      estimate_tracker(benchmark_columns(path, member))$estimate,
      spss,
      label = member
    )
  }
})

test_that("NORC's nonresponse codes become NA without changing estimates", {
  skip_on_cran()
  path <- local_archive()
  people <- benchmark_columns(path)
  kept <- get_tracker(
    path = path,
    variables = c(PERSONID, AGE, PERWGT, USFISH, FISHFIRST25),
    reserved = "keep"
  )

  # A plain mean of the default read leaves out 99, the share NORC's
  # respondents answered; the kept codes inflate it.
  expect_equal(mean(people$USFISH, na.rm = TRUE), 0.311, tolerance = 1e-3)
  expect_gt(mean(kept$USFISH, na.rm = TRUE), 0.47)
  expect_identical(sum(is.na(people$AGE)), 129L)

  # OBSERVE_TRIPS stores 999 without a label; real counts stop at 365.
  trips <- get_tracker(path = path, variables = c(OBSERVE_TRIPS, PERWGT))
  trips_kept <- get_tracker(
    path = path,
    variables = c(OBSERVE_TRIPS, PERWGT),
    reserved = "keep"
  )
  expect_identical(
    sum(is.na(trips$OBSERVE_TRIPS)) - sum(is.na(trips_kept$OBSERVE_TRIPS)),
    188L
  )
  expect_lte(max(trips$OBSERVE_TRIPS, na.rm = TRUE), 365)
  mean_trips <- function(x) {
    weighted.mean(x$OBSERVE_TRIPS, x$PERWGT, na.rm = TRUE)
  }
  expect_equal(mean_trips(trips), 12.8, tolerance = 0.01)
  expect_equal(mean_trips(trips_kept), 30.2, tolerance = 0.01)

  numbers <- c("estimate", "sample_n", "n_eff", "deff", "affirmative_n")
  for (min_age in c(6L, 16L)) {
    expect_identical(
      estimate_tracker(people, min_age = min_age)[numbers],
      estimate_tracker(kept, min_age = min_age)[numbers]
    )
  }
})

test_that("labels are clean and complete in each value representation", {
  skip_on_cran()
  path <- local_archive()
  columns <- c("PERSONID", "AGE", "PERWGT", "USFISH", "FISHFIRST25", "SCHOOL")
  labelled <- get_tracker(path = path, variables = tidyselect::all_of(columns))
  factors <- get_tracker(
    path = path,
    variables = tidyselect::all_of(columns),
    values = "labels"
  )

  # The SPSS file cuts this label at 60 characters; the workbook completes it.
  expect_identical(
    names(attr(labelled$SCHOOL, "labels"))[[4]],
    "Vocational or technical school or some college credit, but no degree"
  )
  expect_identical(levels(factors$USFISH), c("No", "Yes"))

  # Weighted counts of the factor agree with the estimator's total.
  anglers <- sum(factors$PERWGT[factors$USFISH %in% "Yes"])
  expect_identical(round(anglers, -3), 50392000)
  expect_identical(
    estimate_tracker(get_tracker(path = path, values = "codes"))$estimate,
    estimate_tracker(labelled)$estimate
  )
})
