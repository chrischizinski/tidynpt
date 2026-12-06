# NORC codes every option of a refused check-all question 0, the same as an
# option not chosen. These rows copy that structure for the boating question:
# respondent 1 chose motorized boating, 2 chose nothing, 3 refused, 4 refused
# and also chose an option, and 5 was not asked.
boating <- function() {
  tibble::tibble(
    MOTORBOAT = c(1, 0, 0, 1, NA),
    NONMOTORBOAT = c(0, 0, 0, 0, NA),
    NOBOAT = c(0, 1, 0, 0, NA),
    BOAT_REF = c(0, 0, 1, 1, NA)
  )
}

test_that("refused check-all questions stop counting as 'chose none'", {
  data <- boating()[1:3, ]
  recoded <- tracker_recode_refusals(data)

  # The refusal no longer lowers the share choosing motorized boating.
  expect_equal(mean(data$MOTORBOAT), 1 / 3)
  expect_equal(mean(recoded$MOTORBOAT, na.rm = TRUE), 1 / 2)
  expect_identical(recoded$NOBOAT, c(0, 1, NA))
  # Answers, and the record of who refused, are untouched.
  expect_identical(recoded[1:2, ], data[1:2, ])
  expect_identical(recoded$BOAT_REF, data$BOAT_REF)
})

test_that("a refusal that also chooses an option keeps the answer and warns", {
  expect_snapshot(recoded <- tracker_recode_refusals(boating()))
  expect_identical(recoded$MOTORBOAT, c(1, 0, NA, 1, NA))
})

test_that("an 'Unsure' option is not an answer that blocks the recode", {
  data <- tibble::tibble(
    TS_PUBOUTDOOR = c(0, 1),
    TS_RANGE_DK = c(1, 0),
    TS_RANGE_REF = c(1, 0)
  )
  recoded <- expect_no_warning(tracker_recode_refusals(data))
  expect_identical(recoded$TS_PUBOUTDOOR, c(NA, 1))
  expect_identical(recoded$TS_RANGE_DK, c(NA, 0))
})

test_that("the recode works for every way get_tracker() returns values", {
  data <- boating()[1:3, ]
  labels <- rlang::set_names(c(0, 1), c("No", "Yes"))
  labelled <- dplyr::mutate(
    data,
    dplyr::across(dplyr::everything(), \(x) haven::labelled(x, labels))
  )
  factors <- tracker_as_factor(labelled)
  csv_text <- dplyr::mutate(
    data,
    dplyr::across(dplyr::everything(), \(x) c("0 - No", "1 - Yes")[x + 1])
  )
  lower <- dplyr::rename_with(data, tolower)

  expect_identical(
    as.numeric(tracker_recode_refusals(labelled)$MOTORBOAT),
    c(1, 0, NA)
  )
  expect_identical(
    as.character(tracker_recode_refusals(factors)$MOTORBOAT),
    c("Yes", "No", NA)
  )
  expect_identical(
    tracker_recode_refusals(csv_text)$MOTORBOAT,
    c("1 - Yes", "0 - No", NA)
  )
  expect_identical(tracker_recode_refusals(lower)$motorboat, c(1, 0, NA))
})

test_that("options without their refusal column are kept and reported", {
  data <- boating()[1:3, ]
  expect_snapshot(kept <- tracker_recode_refusals(data[c("MOTORBOAT")]))
  expect_identical(kept$MOTORBOAT, data$MOTORBOAT)
  # Columns outside any family pass through silently.
  other <- tibble::tibble(AGE = c(30, 40))
  expect_identical(expect_no_warning(tracker_recode_refusals(other)), other)
})

test_that("check-all families are listed per release", {
  families <- tracker_check_all()
  expect_identical(length(unique(families$family)), 36L)
  expect_identical(anyDuplicated(families$item), 0L)
  expect_true(all(grepl("_REF$", families$refused)))
  expect_identical(
    families$item[families$family == "INT"],
    c(
      "INT_WW",
      "INT_BIRDING",
      "INT_FISHING",
      "INT_HUNTING",
      "INT_ARCHERY",
      "INT_BOATING",
      "INT_TS",
      "INT_NONE"
    )
  )
  expect_snapshot(tracker_check_all(year = 2019), error = TRUE)
})

# The family table is inferred from the file layout, so check it against the
# data: a family is real only if its refusers chose nothing in it.
test_that("each family's refusers chose no option in the 2025 data", {
  skip_on_cran()
  path <- Sys.getenv("TIDYNPT_ARCHIVE")
  skip_if(!nzchar(path) || !file.exists(path), "TIDYNPT_ARCHIVE is not set.")
  data <- get_tracker(path = path, values = "codes")
  families <- tracker_check_all()

  expect_true(all(c(families$refused, families$item) %in% names(data)))
  conflicts <- vapply(
    unique(families$family),
    function(family) {
      rows <- families[families$family == family, ]
      refused <- data[[rows$refused[[1]]]] %in% 1
      chose <- Reduce(`|`, lapply(data[rows$item[!rows$unsure]], `%in%`, 1))
      sum(refused & chose)
    },
    integer(1)
  )
  expect_identical(conflicts[conflicts > 0], c(BOAT = 13L))

  # Refusals pulled the 'yes' share of interest items toward zero.
  recoded <- suppressWarnings(tracker_recode_refusals(data))
  expect_identical(
    sum(is.na(recoded$INT_FISHING) & !is.na(data$INT_FISHING)),
    745L
  )
  expect_gt(
    mean(recoded$INT_FISHING, na.rm = TRUE),
    mean(data$INT_FISHING, na.rm = TRUE)
  )
})
