# The fixture mirrors NORC's workbook: layout columns that the package drops,
# and a Codebook sheet that names each variable only on its first code row.
local_codebook <- function(
  directory = withr::local_tempdir(.local_envir = parent.frame())
) {
  path <- file.path(directory, "NORC_TRACKER_PUF_2026_CODEBOOK.xlsx")
  writexl::write_xlsx(
    list(
      "Variable List" = data.frame(
        Position = c(1, 2),
        Variable = c("USFISH", "AGE"),
        `Column Width` = c(8, 8),
        Alignment = c("Right", "Right"),
        Label = c("Fished in 2025", "Age in years"),
        check.names = FALSE
      ),
      Codebook = data.frame(
        Variable = c("USFISH", NA, NA, "AGE", NA),
        `Variable Label` = c("Fished in 2025", NA, NA, "Age in years", NA),
        Value = c("0", "1", "99", "90", "999"),
        `Value Label` = c("No", "Yes", "Refused", "90 or older", "Unknown"),
        check.names = FALSE
      )
    ),
    path
  )
  path
}

test_that("the variable table keeps names, labels, and positions only", {
  variables <- tracker_codebook(path = local_codebook())
  expect_identical(
    variables,
    tibble::tibble(
      name = c("USFISH", "AGE"),
      label = c("Fished in 2025", "Age in years"),
      position = 1:2
    )
  )
})

test_that("every response code is keyed to its variable", {
  # NORC leaves the variable name blank after its first code. Without filling
  # it down, filtering on a name would silently drop most of its codes.
  values <- tracker_codebook(path = local_codebook(), table = "values")
  usfish <- dplyr::filter(values, name == "USFISH")
  expect_identical(usfish$value, c("0", "1", "99"))
  expect_identical(usfish$value_label, c("No", "Yes", "Refused"))
  expect_false(anyNA(values$name))

  # Codes are text so they join with any code list without type coercion.
  expect_type(values$value, "character")
  expect_named(
    values,
    c("name", "value", "value_label", "value_num", "value_type", "label_clean")
  )
})

test_that("the codebook is found inside the release ZIP", {
  directory <- withr::local_tempdir()
  folder <- file.path(directory, "release")
  dir.create(folder)
  local_codebook(folder)
  archive <- file.path(directory, "public-use.zip")
  zip::zipr(archive, folder)

  expect_identical(
    tracker_codebook(path = archive, table = "values")$name,
    c("USFISH", "USFISH", "USFISH", "AGE", "AGE")
  )
})

test_that("a ZIP without the codebook says how to recover", {
  directory <- withr::local_tempdir()
  source <- file.path(directory, "responses.csv")
  writeLines(c("ID", "1"), source)
  archive <- file.path(directory, "public-use.zip")
  zip::zipr(archive, source)

  expect_snapshot(tracker_codebook(path = archive), error = TRUE)
})

# NORC's own label text, so the derived columns are tested on real formats.
local_norc_codebook <- function(
  directory = withr::local_tempdir(.local_envir = parent.frame())
) {
  path <- file.path(directory, "NORC_TRACKER_PUF_2026_CODEBOOK.xlsx")
  writexl::write_xlsx(
    list(
      "Variable List" = data.frame(
        Position = 1:4,
        Variable = c("USFISH", "AFWA_REGION", "AGEGROUP", "FWTRIPS"),
        Label = c(
          "Did you go fishing in 2025?",
          "AFWA region of residence",
          "Age group",
          "Number of freshwater fishing trips"
        )
      ),
      Codebook = data.frame(
        Variable = c("USFISH", NA, NA, "AFWA_REGION", NA, "AGEGROUP"),
        Value = c("0", "1", "99", "1", "4", "2"),
        `Value Label` = c(
          "0 - No",
          "1 - Yes",
          "99 - DON'T KNOW/SKIPPED/REFUSED",
          "1 - West",
          "4 - Southeast",
          "18 - 24 years"
        ),
        check.names = FALSE
      )
    ),
    path
  )
  path
}

test_that("response codes say which are nonresponse and how get_tracker labels them", {
  values <- tracker_codebook(path = local_norc_codebook(), table = "values")

  expect_identical(values$value_num, c(0, 1, 99, 1, 4, 2))
  # value_type documents the rule get_tracker() applies, so users can see
  # which codes become NA without reading the source.
  expect_identical(
    values$value_type,
    c("response", "response", "nonresponse", "response", "response", "response")
  )
  # Labels match get_tracker(): the prefix goes only when it repeats the code.
  expect_identical(
    values$label_clean,
    c(
      "No",
      "Yes",
      "DON'T KNOW/SKIPPED/REFUSED",
      "West",
      "Southeast",
      "18 - 24 years"
    )
  )
  # NORC's published text stays alongside for tracing.
  expect_identical(values$value_label[[1]], "0 - No")
})

test_that("lookup searches names and question text without reading the data", {
  path <- local_norc_codebook()

  expect_identical(
    tracker_lookup("fish", path = path)$name,
    c("USFISH", "FWTRIPS")
  )
  expect_identical(tracker_lookup("^afwa", path = path)$name, "AFWA_REGION")
  expect_named(
    tracker_lookup("fish", path = path),
    c("name", "label", "position")
  )

  # Response labels are searched only on request.
  expect_identical(nrow(tracker_lookup("southeast", path = path)), 0L)
  expect_identical(
    tracker_lookup("southeast", path = path, include_values = TRUE)$name,
    "AFWA_REGION"
  )
  # The code prefix is not searchable text, so "4 -" finds nothing.
  expect_identical(
    nrow(tracker_lookup("4 -", path = path, include_values = TRUE)),
    0L
  )
  expect_snapshot(tracker_lookup(c("a", "b"), path = path), error = TRUE)
})
