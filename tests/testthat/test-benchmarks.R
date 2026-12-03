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
