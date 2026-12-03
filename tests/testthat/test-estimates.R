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
  expect_snapshot(
    estimate_tracker(dplyr::bind_rows(data, data)),
    error = TRUE
  )
})
