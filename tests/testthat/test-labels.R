# NORC writes each code into its value label ("1 - Yes"). Left as is, every
# factor level and plot legend repeats the code, and tools that add their own
# prefix print it twice ("[1] 1 - Yes").
labelled_fixture <- function() {
  tibble::tibble(
    USFISH = haven::labelled(
      c(1, 0, 99),
      labels = c(
        "0 - No" = 0,
        "1 - Yes" = 1,
        "99 - DON'T KNOW/SKIPPED/REFUSED" = 99
      ),
      label = "Did you fish?"
    ),
    F_WHO = haven::labelled(
      c(4, 2, 4),
      labels = c("2 - Friend" = 2, "4  - Child" = 4)
    ),
    AGEGROUP = haven::labelled(
      c(2, 1, 2),
      labels = c("16 - 17 years" = 1, "18 - 24 years" = 2)
    ),
    AGE = haven::labelled(
      c(40, 90, 999),
      labels = c(
        "90 years old or older" = 90,
        "999 - DON'T KNOW/SKIPPED/REFUSED" = 999
      )
    ),
    FWTRIPS = c(99, 3, 5)
  )
}

local_sav <- function(data, envir = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".sav", .local_envir = envir)
  haven::write_sav(data, path)
  path
}

test_that("value labels drop only a prefix that repeats the code", {
  data <- get_tracker(path = local_sav(labelled_fixture()))

  expect_identical(attr(data$USFISH, "labels"), c(No = 0, Yes = 1))
  # Two spaces before the dash appear in NORC's *_WHO labels.
  expect_identical(attr(data$F_WHO, "labels"), c(Friend = 2, Child = 4))
  # "18 - 24 years" is an age range on code 2, not a code prefix.
  expect_identical(
    names(attr(data$AGEGROUP, "labels")),
    c("16 - 17 years", "18 - 24 years")
  )
  expect_identical(names(attr(data$AGE, "labels")), "90 years old or older")
  expect_identical(as.numeric(data$USFISH), c(1, 0, NA))
})

test_that("values chooses labelled codes, plain codes, or factors", {
  path <- local_sav(labelled_fixture())

  codes <- get_tracker(path = path, values = "codes")
  expect_identical(as.numeric(codes$USFISH), c(1, 0, NA))
  expect_false(haven::is.labelled(codes$USFISH))
  expect_identical(attr(codes$USFISH, "label"), "Did you fish?")

  labels <- get_tracker(path = path, values = "labels")
  expect_identical(
    labels$USFISH,
    structure(
      factor(c("Yes", "No", NA), levels = c("No", "Yes")),
      label = "Did you fish?"
    )
  )
  # Levels follow the codes, so ordered scales keep their order.
  expect_identical(levels(labels$F_WHO), c("Friend", "Child"))
  # AGE labels mark only the top code, so a factor would give one level per
  # age. It stays numeric.
  expect_false(haven::is.labelled(labels$AGE))
  expect_identical(as.numeric(labels$AGE), c(40, 90, NA))
  expect_identical(as.numeric(labels$FWTRIPS), c(99, 3, 5))

  # Factors let filters use the label text.
  expect_identical(nrow(dplyr::filter(labels, USFISH == "Yes")), 1L)
})

test_that("plain codes keep SPSS missing codes when reserved codes are kept", {
  path <- local_sav(tibble::tibble(
    FISH = haven::labelled_spss(
      c(1, 9),
      labels = c(Yes = 1, Skipped = 9),
      na_values = 9
    )
  ))
  expect_identical(
    as.numeric(
      get_tracker(path = path, reserved = "keep", values = "codes")$FISH
    ),
    c(1, 9)
  )
})

test_that("the helpers convert data read with reserved codes kept", {
  kept <- get_tracker(path = local_sav(labelled_fixture()), reserved = "keep")
  # Labels have already lost their prefix here, so the nonresponse rule must
  # recognise the bare text as well.
  expect_identical(
    names(attr(kept$USFISH, "labels"))[[3]],
    "DON'T KNOW/SKIPPED/REFUSED"
  )

  cleaned <- tracker_reserved_to_na(kept, c(USFISH, AGE))
  expect_identical(as.numeric(cleaned$USFISH), c(1, 0, NA))
  expect_identical(as.numeric(cleaned$AGE), c(40, 90, NA))
  expect_identical(as.numeric(cleaned$FWTRIPS), c(99, 3, 5))

  factors <- tracker_as_factor(cleaned, USFISH)
  expect_identical(levels(factors$USFISH), c("No", "Yes"))
  expect_true(haven::is.labelled(factors$F_WHO))

  # Converting before removing nonresponse keeps it as a level, which is
  # why the documentation says to remove it first.
  expect_identical(
    levels(tracker_as_factor(kept, USFISH)$USFISH),
    c("No", "Yes", "DON'T KNOW/SKIPPED/REFUSED")
  )
})

test_that("labels cut short in the SPSS file are completed from the workbook", {
  # NORC's SPSS file stops value labels at 60 characters; its workbook has
  # the full text but lacks some codes the SPSS file labels.
  full <- paste(
    "4 - Vocational or technical school or some college credit,",
    "but no degree"
  )
  directory <- withr::local_tempdir()
  release <- tracker_releases()
  haven::write_sav(
    tibble::tibble(
      SCHOOL = haven::labelled(
        c(4, 1, 99),
        labels = rlang::set_names(
          c(1, 4, 99),
          c(
            "1 - No formal educaton",
            substr(full, 1, 60),
            "99 - DON'T KNOW/SKIPPED/REFUSED"
          )
        )
      )
    ),
    file.path(directory, release$data_file)
  )
  writexl::write_xlsx(
    list(
      "Variable List" = data.frame(
        Position = 1,
        Variable = "SCHOOL",
        Label = "x"
      ),
      Codebook = data.frame(
        Variable = c("SCHOOL", NA),
        Value = c("1", "4"),
        `Value Label` = c("1 - No formal education", full),
        check.names = FALSE
      )
    ),
    file.path(directory, release$codebook_file)
  )
  archive <- file.path(directory, "release.zip")
  zip::zipr(
    archive,
    file.path(directory, c(release$data_file, release$codebook_file))
  )

  data <- get_tracker(path = archive, reserved = "keep")
  expect_identical(
    names(attr(data$SCHOOL, "labels")),
    c(
      # A workbook label that differs in other ways leaves the file's text.
      "No formal educaton",
      sub("^4 - ", "", full),
      # A code the workbook omits keeps the file's label.
      "DON'T KNOW/SKIPPED/REFUSED"
    )
  )

  # The data file alone has no workbook to complete it from.
  alone <- get_tracker(path = file.path(directory, release$data_file))
  expect_identical(
    names(attr(alone$SCHOOL, "labels"))[[2]],
    sub("^4 - ", "", substr(full, 1, 60))
  )
})

test_that("the estimator explains how to read data it can use", {
  data <- tibble::tibble(
    PERSONID = 1:2,
    AGE = 30,
    PERWGT = 1,
    USFISH = factor(c("Yes", "No"))
  )
  expect_snapshot(estimate_tracker(data), error = TRUE)
})

test_that("an unknown values option is rejected", {
  expect_snapshot(
    get_tracker(path = "unused.zip", values = "text"),
    error = TRUE
  )
})
