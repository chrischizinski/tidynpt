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
  expect_named(values, c("name", "value", "value_label"))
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
