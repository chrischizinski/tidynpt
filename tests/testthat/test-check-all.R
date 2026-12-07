# NORC codes every option of an unanswered check-all question 0, the same as an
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
  recoded <- tracker_recode_check_all(data)

  # The refusal no longer lowers the share choosing motorized boating.
  expect_equal(mean(data$MOTORBOAT), 1 / 3)
  expect_equal(mean(recoded$MOTORBOAT, na.rm = TRUE), 1 / 2)
  expect_identical(recoded$NOBOAT, c(0, 1, NA))
  # Answers, and the record of who refused, are untouched.
  expect_identical(recoded[1:2, ], data[1:2, ])
  expect_identical(recoded$BOAT_REF, data$BOAT_REF)
})

test_that("a refusal that also chooses an option keeps the answer and warns", {
  expect_snapshot(recoded <- tracker_recode_check_all(boating()))
  expect_identical(recoded$MOTORBOAT, c(1, 0, NA, 1, NA))
})

# Wildlife-watching locations: respondent 1 chose federal land, 2 answered
# "Unsure", 3 refused and was marked unsure, and 4 was unsure but also chose
# state land.
locations <- function() {
  tibble::tibble(
    W_FEDLAND = c(1, 0, 0, 0),
    W_STATELAND = c(0, 0, 0, 1),
    W_LOC_DK = c(0, 1, 1, 1),
    W_LOC_REF = c(0, 0, 1, 0)
  )
}

test_that("an 'Unsure' answer is no answer, unless the user keeps it", {
  data <- locations()[1:3, ]
  recoded <- expect_no_warning(tracker_recode_check_all(data))

  # Unsure is not "not federal land", so it leaves the denominator.
  expect_identical(recoded$W_FEDLAND, c(1, NA, NA))
  expect_identical(mean(recoded$W_FEDLAND, na.rm = TRUE), 1)
  # The record of who was unsure or refused is kept.
  expect_identical(recoded$W_LOC_DK, data$W_LOC_DK)
  expect_identical(recoded$W_LOC_REF, data$W_LOC_REF)

  kept <- tracker_recode_check_all(data, unsure = "keep")
  expect_identical(kept$W_FEDLAND, c(1, 0, NA))
})

test_that("an 'Unsure' answer that also chooses an option keeps the answer", {
  expect_snapshot(recoded <- tracker_recode_check_all(locations()))
  expect_identical(recoded$W_STATELAND, c(0, NA, NA, 1))
})

test_that("a missing 'Unsure' column is reported, and refusals still recode", {
  data <- locations()[1:3, c("W_FEDLAND", "W_LOC_REF")]
  expect_snapshot(recoded <- tracker_recode_check_all(data))
  expect_identical(recoded$W_FEDLAND, c(1, 0, NA))
  expect_no_warning(tracker_recode_check_all(data, unsure = "keep"))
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
    as.numeric(tracker_recode_check_all(labelled)$MOTORBOAT),
    c(1, 0, NA)
  )
  expect_identical(
    as.character(tracker_recode_check_all(factors)$MOTORBOAT),
    c("Yes", "No", NA)
  )
  expect_identical(
    tracker_recode_check_all(csv_text)$MOTORBOAT,
    c("1 - Yes", "0 - No", NA)
  )
  expect_identical(tracker_recode_check_all(lower)$motorboat, c(1, 0, NA))
  readable <- dplyr::rename(
    data,
    boat_motor_2025 = MOTORBOAT,
    boat_nonmotor_2025 = NONMOTORBOAT,
    boat_none_2025 = NOBOAT,
    boat_2025_refused = BOAT_REF
  )
  expect_identical(
    tracker_recode_check_all(readable)$boat_motor_2025,
    c(1, 0, NA)
  )
})

test_that("options without their refusal column are kept and reported", {
  data <- boating()[1:3, ]
  expect_snapshot(kept <- tracker_recode_check_all(data[c("MOTORBOAT")]))
  expect_identical(kept$MOTORBOAT, data$MOTORBOAT)
  # Columns outside any family pass through silently.
  other <- tibble::tibble(AGE = c(30, 40))
  expect_identical(expect_no_warning(tracker_recode_check_all(other)), other)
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

test_that("race options become NA where NORC flags no race chosen", {
  data <- tibble::tibble(
    RACE = c(1, 1, 0),
    RACE1 = c(1, 0, 0),
    RACE2 = c(0, 1, 0),
    RACE3 = 0,
    RACE4 = 0,
    RACE5 = 0,
    RACE6 = 0
  )
  recoded <- expect_no_warning(tracker_recode_check_all(data))

  # A respondent with no race recorded is not "not white": without the
  # recode, the white share would count them as 0 and read 1/3, not 1/2.
  expect_identical(recoded$RACE1, c(1, 0, NA))
  expect_equal(mean(recoded$RACE1, na.rm = TRUE), 1 / 2)
  expect_identical(recoded$RACE6, c(0, 0, NA))
  # RACE stays as the record of who gave no race.
  expect_identical(recoded$RACE, data$RACE)
  expect_identical(recoded[1:2, ], data[1:2, ])

  # Readable names work too.
  readable <- data
  names(readable) <- unname(readable_names(2025)[names(data)])
  expect_identical(
    tracker_recode_check_all(readable)[[names(readable)[[2]]]],
    c(1, 0, NA)
  )

  # Without RACE the rows can't be told apart, so nothing changes and the
  # warning names the column to import.
  expect_snapshot(kept <- tracker_recode_check_all(data[-1]))
  expect_identical(kept, data[-1])
})

# The family table is inferred from the file layout, so check it against the
# data: a family is real only if its refusers chose nothing in it.
test_that("each family's unanswered rows chose no option in the 2025 data", {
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
      markers <- c(rows$refused[[1]], rows$item[rows$unsure])
      unanswered <- Reduce(`|`, lapply(data[markers], `%in%`, 1))
      chose <- Reduce(`|`, lapply(data[rows$item[!rows$unsure]], `%in%`, 1))
      sum(unanswered & chose)
    },
    integer(1)
  )
  expect_identical(conflicts[conflicts > 0], c(BOAT = 13L))

  # Refusals pulled the 'yes' share of interest items toward zero.
  recoded <- suppressWarnings(tracker_recode_check_all(data))
  expect_identical(
    sum(is.na(recoded$INT_FISHING) & !is.na(data$INT_FISHING)),
    745L
  )
  expect_gt(
    mean(recoded$INT_FISHING, na.rm = TRUE),
    mean(data$INT_FISHING, na.rm = TRUE)
  )

  # "Unsure" answers to the location questions change only by default.
  kept <- suppressWarnings(tracker_recode_check_all(data, unsure = "keep"))
  newly_na <- function(column) {
    sum(is.na(recoded[[column]]) & !is.na(kept[[column]]))
  }
  expect_identical(newly_na("W_FEDLAND"), 435L)
  expect_identical(newly_na("H_FEDLAND"), 297L)
  expect_identical(newly_na("TS_PUBOUTDOOR"), 0L)

  # The race recode follows NORC's RACE flag. Those rows are exactly the
  # ones whose single-race question SCRACE is nonresponse, so the multi-race
  # and single-race columns now agree on who answered.
  race_na <- is.na(recoded$RACE1)
  expect_identical(sum(race_na), 37L)
  expect_identical(race_na, is.na(data$SCRACE))
  expect_true(all(is.na(recoded[race_na, paste0("RACE", 1:6)])))
})
