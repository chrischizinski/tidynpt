test_that("shares keep nonresponse in the denominator, as published totals do", {
  data <- tibble::tibble(
    PERSONID = 1:4,
    AGE = 30,
    PERWGT = c(100, 300, 50, 50),
    USFISH = c(1, 0, 99, NA)
  )
  # Only the first person fished; the two who didn't answer still count
  # among the 500 people represented.
  expect_identical(tracker_share(data$USFISH, data$PERWGT), 100 / 500)
  # The share is the weighted count from estimate_tracker() over everyone,
  # so the two functions can't disagree about who is an angler.
  expect_identical(
    tracker_share(data$USFISH, data$PERWGT),
    estimate_tracker(data)$estimate / sum(data$PERWGT)
  )
})

test_that("shares follow dplyr groups", {
  data <- tibble::tibble(
    region = c("West", "West", "South", "South"),
    fish = c(1, 0, 1, 1),
    weight = c(1, 3, 2, 2)
  )
  result <- data |>
    dplyr::group_by(region) |>
    dplyr::summarise(rate = tracker_share(fish, weight))
  expect_identical(result$region, c("South", "West"))
  expect_identical(result$rate, c(1, 0.25))
})

test_that("both yes/no codings and combined answers count only yes", {
  weight <- c(1, 1, 1, 1)
  # NORC codes some yes/no questions 1 = yes, 2 = no.
  expect_identical(tracker_share(c(1, 2, 2, NA), weight), 0.25)
  # A logical answer combines questions, as for wildlife watching at home
  # or away; NA counts as no.
  expect_identical(tracker_share(c(TRUE, FALSE, NA, TRUE), weight), 0.5)
  # Labelled codes from get_tracker()'s default are numbers.
  labelled <- haven::labelled_spss(
    c(1, 0, 99, 1),
    labels = c(Yes = 1, No = 0, Refused = 99),
    na_values = 99
  )
  expect_identical(tracker_share(labelled, weight), 0.5)
})

test_that("answers that can't be read as yes/no are refused, not counted as no", {
  weight <- c(1, 1, 1)
  # Labels would match no code 1 and silently give a share of 0.
  expect_snapshot(tracker_share(c("Yes", "No", "Yes"), weight), error = TRUE)
  expect_snapshot(
    tracker_share(factor(c("Yes", "No", "Yes")), weight),
    error = TRUE
  )
  # A categorical answer's code 1 is one category, not yes.
  expect_snapshot(tracker_share(c(1, 3, 5), weight), error = TRUE)
})

test_that("weights must be one usable case weight per answer", {
  expect_snapshot(tracker_share(c(1, 0), c(1, NA)), error = TRUE)
  expect_error(tracker_share(c(1, 0), c(1, -1)), "nonnegative")
  expect_error(tracker_share(c(1, 0), 1), "one finite")
  expect_error(tracker_share(c(1, 0), c("1", "2")), "one finite")
})
