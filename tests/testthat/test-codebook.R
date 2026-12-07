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

test_that("the variable table keeps NORC's names, labels, and positions", {
  variables <- tracker_codebook(path = local_codebook())
  expect_identical(variables$name, c("USFISH", "AGE"))
  expect_identical(variables$label, c("Fished in 2025", "Age in years"))
  expect_identical(variables$position, 1:2)
  # Package-derived columns follow NORC's, so existing code keeps working.
  expect_named(
    variables,
    c(
      "name",
      "label",
      "position",
      "label_short",
      "section",
      "family",
      "name_readable",
      "value_scheme",
      "has_nonresponse",
      "label_source"
    )
  )
})

test_that("derived columns place each variable in its question and section", {
  directory <- withr::local_tempdir()
  path <- file.path(directory, "NORC_TRACKER_PUF_2026_CODEBOOK.xlsx")
  stem <- "In which of the previous years did [you/your child] watch wildlife?"
  writexl::write_xlsx(
    list(
      "Variable List" = data.frame(
        Position = c(35, 39, 42, 122, 123, 164),
        Variable = c(
          "AFHYEAR22",
          "AFHYEAR_REF",
          "FISHFIRST25",
          "W_BARRIER1",
          "W_BARRIER2",
          "FWTRIPS"
        ),
        Label = c(
          paste(" [2022]", stem),
          paste("[REFUSED]", stem),
          "Was 2025 the first year you fished?",
          "[Distance to preferred places] How much does this prevent you?",
          "[Not knowing where to go] How much does this prevent you?",
          "Number of freshwater fishing trips"
        )
      ),
      Codebook = data.frame(
        Variable = "AFHYEAR22",
        Value = "0",
        `Value Label` = "0 - No",
        check.names = FALSE
      )
    ),
    path
  )
  variables <- tracker_codebook(path = path)

  # The bracket tag is the short label. readxl trims the leading space
  # NORC writes before some tags, such as AFHYEAR22's.
  expect_identical(
    variables$label_short,
    c(
      "2022",
      "REFUSED",
      NA,
      "Distance to preferred places",
      "Not knowing where to go",
      NA
    )
  )
  # Sections follow file position, so FWTRIPS needs no prefix to be fishing.
  expect_identical(
    variables$section,
    c(
      "participation",
      "participation",
      "participation",
      "wildlife_watching",
      "wildlife_watching",
      "fishing"
    )
  )
  # A check-all refusal column joins its family; a lone numbered name, such
  # as FISHFIRST25, is not a battery.
  expect_identical(
    variables$family,
    c("AFHYEAR", "AFHYEAR", NA, "W_BARRIER", "W_BARRIER", NA)
  )
  expect_identical(
    variables$name_readable,
    c(
      "afh_2022",
      "afh_prior_years_refused",
      "fish_first_2025",
      "ww_barrier_distance",
      "ww_barrier_where",
      "fish_fresh_trips"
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

test_that("variables say how they code answers and which codes become NA", {
  directory <- withr::local_tempdir()
  path <- file.path(directory, "NORC_TRACKER_PUF_2026_CODEBOOK.xlsx")
  writexl::write_xlsx(
    list(
      "Variable List" = data.frame(
        Position = 1:7,
        Variable = c(
          "USFISH",
          "F_SONAR",
          "SEX",
          "AGE",
          "BGHUNT",
          "OBSERVE_TRIPS",
          "PERWGT"
        ),
        Label = c(
          "Fished in 2025",
          "Use sonar",
          "Sex",
          "Age",
          "Big game",
          "Trips",
          "Weight"
        )
      ),
      Codebook = data.frame(
        Variable = c(
          "USFISH",
          NA,
          NA,
          "F_SONAR",
          NA,
          NA,
          NA,
          "SEX",
          NA,
          "AGE",
          NA,
          "BGHUNT",
          NA
        ),
        Value = c(
          "0",
          "1",
          "99",
          "1",
          "2",
          "77",
          "99",
          "1",
          "2",
          "90",
          "999",
          "0",
          "1"
        ),
        `Value Label` = c(
          "0 - No",
          "1 - Yes",
          "99 - DON'T KNOW/SKIPPED/REFUSED",
          "1 - Yes",
          "2 - No",
          "77 - Unsure",
          "99 - SKIPPED/REFUSED",
          "1 - Male",
          "2 - Female",
          "90 years old or older",
          "999 - DON'T KNOW/SKIPPED/REFUSED",
          "0 - No",
          "1 - Yes"
        ),
        check.names = FALSE
      )
    ),
    path
  )
  variables <- tracker_codebook(path = path)

  # Yes/no code differs by column, so code that tests for "Yes" has to know
  # which number to compare against. AGE labels only its top code, so its
  # values are plain numbers, not categories.
  expect_identical(
    variables$value_scheme,
    c(
      "yes_no_01",
      "yes_no_12",
      "categorical",
      "unlabelled",
      "yes_no_01",
      "unlabelled",
      "unlabelled"
    )
  )
  # has_nonresponse follows get_tracker(): labelled nonresponse, the 99 the
  # workbook omits for BGHUNT, and OBSERVE_TRIPS's unlabelled 999. A column
  # flagged FALSE here must come back from get_tracker() unchanged.
  expect_identical(
    variables$has_nonresponse,
    c(TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, FALSE)
  )
  expect_identical(
    variables$label_source,
    c(
      "workbook",
      "workbook",
      "workbook",
      "workbook",
      "workbook_and_spss",
      "none",
      "none"
    )
  )

  # The values table shows the 99 the workbook leaves out, after BGHUNT's
  # other codes, so the table matches what get_tracker() does.
  values <- tracker_codebook(path = path, table = "values")
  bghunt <- values[values$name == "BGHUNT", ]
  expect_identical(bghunt$value, c("0", "1", "99"))
  expect_identical(bghunt$value_type, c("response", "response", "nonresponse"))
  expect_identical(nrow(values), 14L)

  # Only nonresponse becomes NA. "Unsure" is a real answer, and AGE's 90
  # stands for 90 or older, so analyses of age need to know it is capped.
  expect_identical(
    values$value_type[values$name %in% c("F_SONAR", "AGE")],
    c(
      "response",
      "response",
      "unsure",
      "nonresponse",
      "top_code",
      "nonresponse"
    )
  )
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
    c(
      "name",
      "label",
      "position",
      "label_short",
      "section",
      "family",
      "name_readable",
      "value_scheme",
      "has_nonresponse",
      "label_source"
    )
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

test_that("sections and families fit the 2025 file", {
  skip_on_cran()
  path <- Sys.getenv("TIDYNPT_ARCHIVE")
  skip_if(!nzchar(path) || !file.exists(path), "TIDYNPT_ARCHIVE is not set.")
  variables <- tracker_codebook(path = path)

  expect_false(anyNA(variables$section))
  # Each section is one unbroken run of the file, in questionnaire order.
  runs <- rle(variables$section[order(variables$position)])
  expect_identical(runs$values, tracker_sections(2025)$section)
  expect_identical(
    runs$lengths,
    c(9L, 14L, 60L, 79L, 122L, 118L, 78L, 8L, 9L)
  )
  # A question never spans two sections.
  families <- dplyr::summarise(
    dplyr::filter(variables, !is.na(family)),
    sections = dplyr::n_distinct(section),
    .by = family
  )
  expect_identical(nrow(families), 45L)
  expect_true(all(families$sections == 1L))
  expect_identical(sum(!is.na(variables$label_short)), 176L)

  # Every column has its own readable name, and the names are usable as is.
  expect_false(anyNA(variables$name_readable))
  expect_identical(anyDuplicated(variables$name_readable), 0L)
  expect_identical(
    variables$name_readable,
    make.names(variables$name_readable)
  )
  expect_true(all(grepl("^[a-z][a-z0-9_]*$", variables$name_readable)))
})

test_that("value fields match the 2025 SPSS file that get_tracker() reads", {
  skip_on_cran()
  archive <- Sys.getenv("TIDYNPT_ARCHIVE")
  skip_if(
    !nzchar(archive) || !file.exists(archive),
    "TIDYNPT_ARCHIVE is not set."
  )
  variables <- tracker_codebook(path = archive)
  values <- tracker_codebook(path = archive, table = "values")

  # One row per label in the SPSS file: the workbook's 1,471 plus the six it
  # omits.
  expect_identical(nrow(values), 1477L)
  expect_identical(
    as.vector(table(variables$value_scheme)[
      c("yes_no_01", "yes_no_12", "categorical", "unlabelled")
    ]),
    c(340L, 4L, 123L, 30L)
  )
  expect_identical(
    as.vector(table(variables$label_source)[
      c("workbook", "workbook_and_spss", "none")
    ]),
    c(464L, 6L, 27L)
  )

  # has_nonresponse must agree with the labels get_tracker() acts on, so it
  # is checked against the SPSS file itself rather than the workbook.
  directory <- file.path(withr::local_tempdir(), "spss")
  member <- tracker_zip_entries(archive)
  member <- member[basename(member) == tracker_release(2025)$data_file]
  spss <- haven::read_sav(
    extract_tracker_file(archive, member, directory),
    n_max = 1
  )
  labelled_nonresponse <- vapply(
    spss[variables$name],
    function(x) {
      any(grepl(
        reserved_label,
        names(attr(x, "labels", exact = TRUE)),
        ignore.case = TRUE
      ))
    },
    logical(1)
  )
  expect_identical(
    variables$has_nonresponse,
    unname(labelled_nonresponse) |
      variables$name %in% names(unlabelled_reserved(2025))
  )
  expect_identical(sum(variables$has_nonresponse), 160L)

  # The top band of a set of categories, such as HINCOME's "$200,000 or
  # more", is an ordinary answer; only AGE's 90 caps a column of numbers.
  special <- values[values$value_type %in% c("unsure", "top_code"), ]
  expect_identical(
    paste(special$name, special$value, special$value_type),
    c(
      "AGE 90 top_code",
      "F_SONAR 77 unsure",
      "TS_TIMERANGE 77 unsure",
      "TS_CLOSEST 77 unsure"
    )
  )
})

# The readable names are written by hand, so a slip could pair a name with
# the wrong column. These rules follow from NORC's own naming and catch
# shifted or misplaced names.
test_that("readable names agree with the structure of NORC's names", {
  readable <- readable_names(2025)
  source <- names(readable)
  expect_identical(length(readable), 497L)
  expect_identical(anyDuplicated(unname(readable)), 0L)

  expect_identical(grepl("_REF$", source), grepl("refused$", readable))
  expect_identical(grepl("_DK$", source), grepl("unsure$", readable))
  years <- grepl("YEAR2[1-4]$", source)
  expect_identical(
    unname(sub(".*_", "", readable[years])),
    sub(".*YEAR", "20", source[years])
  )
  expect_identical(
    grepl("^(W|F|H|TS)_BARRIER", source),
    grepl("_barrier_", readable)
  )
  expect_identical(
    grepl("^(W|F|H|TS)_MOTIVATE", source),
    grepl("_motive_", readable)
  )
  expect_identical(grepl("^ID_", source), grepl("^identity_", readable))
  expect_identical(grepl("^INT_", source), grepl("^interest_", readable))
  prefixes <- c(
    W = "ww_",
    F = "fish_",
    FW = "fish_fresh",
    SW = "fish_salt",
    H = "hunt_",
    TS = "target_",
    B = "bird_home",
    BAFH = "bird_afh"
  )
  stem <- sub("_.*", "", source)
  prefixed <- grepl("_", source) & stem %in% names(prefixes)
  expect_true(all(startsWith(readable[prefixed], prefixes[stem[prefixed]])))
  expect_identical(
    unname(readable[c("PERSONID", "PERWGT", "USFISH", "FISHFIRST25")]),
    c("person_id", "weight", "fish_2025", "fish_first_2025")
  )
})
