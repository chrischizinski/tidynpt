test_that("fishing estimates apply case weights within each age universe", {
  data <- tibble::tibble(
    PERSONID = letters[1:5],
    AGE = c(999, 6, 16, 25, 90),
    PERWGT = c(2, 3, 5, 7, 11),
    USFISH = c(1, 0, 1, 99, 0),
    FISHFIRST25 = c(1, NA, 0, NA, NA),
    AFWA_REGION = c(1, 2, 2, 1, 2)
  )
  expect_identical(estimate_tracker(data)$estimate, 7)
  expect_identical(estimate_tracker(data, min_age = 16)$estimate, 5)
  expect_identical(estimate_tracker(data, "first_time")$estimate, 2)

  regional <- data |>
    dplyr::group_by(AFWA_REGION) |>
    estimate_tracker()
  expect_identical(regional$estimate, c(2, 5))
  expect_identical(regional$sample_n, c(2L, 3L))
  # Kish effective sample size, computed by hand from the eligible weights.
  expect_equal(estimate_tracker(data)$n_eff, 28^2 / 208)
  expect_equal(estimate_tracker(data, min_age = 16)$n_eff, 23^2 / 195)
  expect_equal(regional$n_eff, c(9^2 / 53, 19^2 / 155))
  expect_snapshot(
    estimate_tracker(dplyr::bind_rows(data, data)),
    error = TRUE
  )
})

test_that("effective sample size shrinks only as weights become unequal", {
  # Equal weights lose no information, so n_eff matches the record count.
  equal <- tibble::tibble(
    PERSONID = 1:4,
    AGE = 30,
    PERWGT = 5,
    USFISH = c(1, 0, 0, 1)
  )
  expect_equal(estimate_tracker(equal)$n_eff, 4)

  # One dominant weight leaves the estimate resting on about one record.
  skewed <- dplyr::mutate(equal, PERWGT = c(1000, 1, 1, 1))
  result <- estimate_tracker(skewed)
  expect_lt(result$n_eff, 1.01)
  expect_lt(result$n_eff, result$sample_n)
})

test_that("the release year sets the response variables and labels results", {
  data <- tibble::tibble(
    PERSONID = 1:2,
    AGE = 30,
    PERWGT = 4,
    USFISH = c(1, 0)
  )
  release <- tracker_releases()
  result <- estimate_tracker(data, year = release$year)
  expect_identical(result$year, release$year)
  expect_identical(result, estimate_tracker(data))

  # Data from a year the package does not know must not be labeled as the
  # latest release.
  expect_snapshot(estimate_tracker(data, year = 2019), error = TRUE)
})
