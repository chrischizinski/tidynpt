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
  expect_equal(estimate_tracker(equal)$deff, 1)

  # One dominant weight leaves the estimate resting on about one record.
  skewed <- dplyr::mutate(equal, PERWGT = c(1000, 1, 1, 1))
  result <- estimate_tracker(skewed)
  expect_lt(result$n_eff, 1.01)
  expect_lt(result$n_eff, result$sample_n)
  # The design effect is the share of the sample lost to weighting, 1 plus
  # the squared coefficient of variation of the weights, here close to the
  # four records.
  weights <- skewed$PERWGT
  expect_equal(
    result$deff,
    1 + mean((weights - mean(weights))^2) / mean(weights)^2
  )
  expect_gt(result$deff, 3.9)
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

test_that("estimates are the same whether nonresponse is NA or kept", {
  # get_tracker() turns nonresponse into NA by default. Estimates must still
  # match the published totals, which count nonresponse among eligible
  # records but not among anglers, and drop unknown ages only from 16+.
  path <- withr::local_tempfile(fileext = ".sav")
  nonresponse <- "99 - DON'T KNOW/SKIPPED/REFUSED"
  haven::write_sav(
    tibble::tibble(
      PERSONID = letters[1:5],
      AGE = haven::labelled(
        c(999, 6, 16, 25, 90),
        labels = c("999 - DON'T KNOW/SKIPPED/REFUSED" = 999)
      ),
      PERWGT = c(2, 3, 5, 7, 11),
      USFISH = haven::labelled(
        c(1, 0, 1, 99, 0),
        labels = rlang::set_names(
          c(0, 1, 99),
          c("0 - No", "1 - Yes", nonresponse)
        )
      ),
      FISHFIRST25 = haven::labelled(
        c(1, NA, 0, NA, 99),
        labels = rlang::set_names(
          c(0, 1, 99),
          c("0 - No", "1 - Yes", nonresponse)
        )
      ),
      AFWA_REGION = c(1, 2, 2, 1, 2)
    ),
    path
  )
  numbers <- c("estimate", "sample_n", "n_eff", "deff", "affirmative_n")
  for (min_age in c(6L, 16L)) {
    for (measure in c("fished", "first_time")) {
      estimates <- lapply(c("na", "keep"), \(reserved) {
        get_tracker(path = path, reserved = reserved) |>
          dplyr::group_by(AFWA_REGION) |>
          estimate_tracker(measure, min_age = min_age)
      })
      expect_identical(
        estimates[[1]][numbers],
        estimates[[2]][numbers],
        label = paste(measure, min_age)
      )
    }
  }
})

test_that("lower-case names from get_tracker() give the same estimates", {
  data <- tibble::tibble(
    PERSONID = letters[1:5],
    AGE = c(999, 6, 16, 25, 90),
    PERWGT = c(2, 3, 5, 7, 11),
    USFISH = c(1, 0, 1, 99, 0),
    FISHFIRST25 = c(1, NA, 0, NA, NA),
    AFWA_REGION = c(1, 2, 2, 1, 2)
  )
  lower <- dplyr::rename_with(data, tolower)

  for (min_age in c(6L, 16L)) {
    expect_identical(
      estimate_tracker(lower, min_age = min_age),
      estimate_tracker(data, min_age = min_age)
    )
  }
  expect_identical(
    estimate_tracker(lower, "first_time"),
    estimate_tracker(data, "first_time")
  )
  # The grouping column keeps the name the user gave it.
  regional <- estimate_tracker(dplyr::group_by(lower, afwa_region))
  expect_identical(regional$afwa_region, c(1, 2))
  expect_identical(regional$estimate, c(2, 5))

  # With both spellings present the weight column is ambiguous.
  expect_snapshot(
    estimate_tracker(dplyr::mutate(data, perwgt = 1)),
    error = TRUE
  )
  expect_snapshot(
    estimate_tracker(dplyr::select(lower, -perwgt)),
    error = TRUE
  )
})

test_that("readable names from get_tracker() give the same estimates", {
  data <- tibble::tibble(
    PERSONID = letters[1:5],
    AGE = c(999, 6, 16, 25, 90),
    PERWGT = c(2, 3, 5, 7, 11),
    USFISH = c(1, 0, 1, 99, 0),
    FISHFIRST25 = c(1, NA, 0, NA, NA)
  )
  readable <- dplyr::rename(
    data,
    person_id = PERSONID,
    age = AGE,
    weight = PERWGT,
    fish_2025 = USFISH,
    fish_first_2025 = FISHFIRST25
  )
  for (min_age in c(6L, 16L)) {
    expect_identical(
      estimate_tracker(readable, min_age = min_age),
      estimate_tracker(data, min_age = min_age)
    )
  }
  expect_identical(
    estimate_tracker(readable, "first_time"),
    estimate_tracker(data, "first_time")
  )
  expect_snapshot(
    estimate_tracker(dplyr::mutate(readable, PERWGT = 1)),
    error = TRUE
  )
})
