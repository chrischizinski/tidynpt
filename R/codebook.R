#' Read NORC's public-use codebook
#'
#' @inheritParams get_tracker
#' @param table Return one row per source variable (`"variables"`) or per
#'   response code within a source variable (`"values"`).
#' @return A tibble.
#'
#'   The variables table has one row per data column, with its name, NORC's
#'   full question text as `label`, and its position in the data file. The
#'   package adds seven columns, inferred from the 2025 file rather than
#'   published by NORC:
#'
#'   * `label_short`, the bracketed tag that starts some labels, such as
#'     `"2024"`, `"REFUSED"`, or a barrier item's text. `NA` for labels
#'     without one.
#'   * `section`, the questionnaire section: `"sample"` (identifiers, mode,
#'     weight, and geography), `"demographics"`, `"participation"` (whether
#'     and when the person did each activity), `"wildlife_watching"`,
#'     `"fishing"`, `"hunting"`, `"archery_shooting"`, `"identity"`, or
#'     `"interest"`. Sections are runs of the data file, which follows the
#'     questionnaire, so columns without a prefix, such as `FWTRIPS`, are
#'     placed too.
#'   * `family`, the question a column belongs to when one question spans
#'     several columns: a check-all family from [tracker_check_all()],
#'     including its refusal column, or a numbered battery such as
#'     `RACE1`-`RACE6` or `W_BARRIER1`-`W_BARRIER11`. `NA` otherwise.
#'   * `name_readable`, the name `get_tracker(names = "readable")` returns,
#'     written by hand from the question text. Activity prefixes are
#'     `home_` (wildlife around the home), `afh_` (wildlife-watching trips
#'     away from home), `ww_` (wildlife watching), `bird_`, `fish_`,
#'     `hunt_`, `boat_`, `archery_`, and `target_` (target shooting). Year
#'     columns end in the year, such as `fish_2022`, and check-all
#'     companions end in `_none`, `_unsure`, or `_refused`.
#'   * `value_scheme`, how the column codes its answers, read from the value
#'     labels: `"yes_no_01"` (0 = No, 1 = Yes), `"yes_no_12"` (1 = Yes,
#'     2 = No, sometimes 77 = Unsure), `"categorical"` (other labelled
#'     answers, such as `SEX` or `AGEGROUP`), or `"unlabelled"` (plain values,
#'     such as weights, day counts, and `AGE`, which labels only its top code
#'     `90`). Nonresponse codes are not counted.
#'   * `has_nonresponse`, `TRUE` when [get_tracker()] can turn a code in the
#'     column into `NA` by default. This includes the unlabelled `999` in
#'     `OBSERVE_TRIPS`.
#'   * `label_source`, where the column's value labels come from:
#'     `"workbook"` (NORC's codebook workbook), `"workbook_and_spss"` (the
#'     workbook plus a nonresponse code that only NORC's SPSS file labels),
#'     or `"none"`.
#'
#'   The values table has one row per response code. `value` and
#'   `value_label` are NORC's code and label as published, with the code as
#'   text. In 2025 the workbook omits the nonresponse code `99` of six 0/1
#'   columns, such as `BGHUNT`, that the SPSS file labels. The table adds
#'   those rows, with the SPSS file's label, and `label_source` marks the
#'   columns. The package adds three columns: `value_num`, the code as a number
#'   (`NA` if the code is not numeric); `value_type`; and `label_clean`, the label without NORC's code prefix, as
#'   [get_tracker()] returns it. Columns without value labels, such as day
#'   and trip counts, have no rows. So `OBSERVE_TRIPS` has none, although
#'   [get_tracker()] turns its unlabeled `999` into `NA`.
#'
#'   `value_type` is one of:
#'
#'   * `"nonresponse"`, such as `99 - DON'T KNOW/SKIPPED/REFUSED`. These are
#'     the only codes [get_tracker()] turns into `NA` by default.
#'   * `"unsure"`, an answer option labelled "Unsure", such as `77` in
#'     `F_SONAR`. It is a real answer and is kept.
#'   * `"top_code"`, the only labelled value in a column of plain numbers,
#'     whose label marks it as open-ended, such as `90` in `AGE` ("90 years
#'     old or older"). It is kept, but it stands for that value or more.
#'   * `"response"`, any other answer. This includes the top band of a set of
#'     categories, such as `HINCOME`'s "$200,000 or more".
#' @export
tracker_codebook <- function(
  year = NULL,
  path = NULL,
  table = c("variables", "values")
) {
  table <- rlang::arg_match(table)
  release <- tracker_release(year)
  path <- tracker_path(release, path)
  if (tolower(tools::file_ext(path)) == "zip") {
    member <- tracker_zip_entries(path)
    member <- member[basename(member) == release$codebook_file]
    if (length(member) != 1L) {
      cli::cli_abort(c(
        "Couldn't identify a single NORC codebook in {.file {basename(path)}}.",
        "i" = "Use the official NORC ZIP or supply the codebook workbook directly with {.arg path}."
      ))
    }
    directory <- tempfile("tidynpt-")
    on.exit(unlink(directory, recursive = TRUE), add = TRUE)
    path <- extract_tracker_file(path, member, directory)
  }

  values <- read_values(path, release$year)
  if (table == "values") {
    return(values)
  }
  data <- readxl::read_excel(path, sheet = "Variable List")
  variables <- tibble::tibble(
    name = data[["Variable"]],
    label = data[["Label"]],
    position = as.integer(data[["Position"]])
  )
  describe_variables(variables, values, release$year)
}

read_values <- function(path, year) {
  values <- readxl::read_excel(path, sheet = "Codebook", col_types = "text") |>
    dplyr::transmute(
      name = .data$Variable,
      value = .data$Value,
      value_label = .data[["Value Label"]]
    ) |>
    tidyr::fill("name") |>
    dplyr::filter(!is.na(.data$value))

  # Add the codes the workbook leaves out but the SPSS file labels, after
  # their variable's other codes. A workbook that already has them, or lacks
  # the variable, is left alone.
  missing <- spss_only_labels(year)
  missing <- missing[
    missing$name %in%
      values$name &
      !paste(missing$name, missing$value) %in%
        paste(values$name, values$value),
  ]
  values <- rbind(values, missing)
  values <- values[order(match(values$name, unique(values$name))), ]

  values <- dplyr::mutate(
    values,
    value_num = suppressWarnings(as.numeric(.data$value)),
    label_clean = strip_prefix_text(.data$value_label, .data$value_num),
    value_type = dplyr::case_when(
      grepl(reserved_label, .data$value_label, ignore.case = TRUE) ~
        "nonresponse",
      grepl("^unsure$", trimws(.data$label_clean), ignore.case = TRUE) ~
        "unsure",
      .default = "response"
    )
  )
  values <- values[c(
    "name",
    "value",
    "value_label",
    "value_num",
    "value_type",
    "label_clean"
  )]

  # A top code is the only labelled answer in a column of plain numbers,
  # such as AGE's "90 years old or older". The top band of a set of
  # categories, such as HINCOME's "$200,000 or more", is an ordinary answer.
  answers <- stats::ave(
    values$value_type != "nonresponse",
    values$name,
    FUN = sum
  )
  open_ended <- grepl(
    "\\bor (older|more|over)$|\\band (older|over)$|\\+$",
    trimws(values$label_clean),
    ignore.case = TRUE
  )
  values$value_type[
    values$value_type == "response" & answers == 1 & open_ended
  ] <- "top_code"
  values
}

label_tag <- "^\\[([^]]*)\\]"

describe_variables <- function(variables, values, year) {
  tagged <- grepl(label_tag, variables$label)
  variables$label_short <- NA_character_
  variables$label_short[tagged] <- sub(
    paste0(label_tag, ".*$"),
    "\\1",
    variables$label[tagged]
  )

  sections <- tracker_sections(year)
  variables$section <- sections$section[
    findInterval(variables$position, sections$first)
  ]

  families <- tracker_check_all(year)
  members <- rbind(
    data.frame(name = families$item, family = families$family),
    unique(data.frame(name = families$refused, family = families$family))
  )
  # Numbered batteries, such as RACE1-RACE6, share a stem ending in a
  # non-digit. A stem needs two members, so FISHFIRST25 is not a family.
  stem <- sub("^(.*[^0-9])[0-9]+$", "\\1", variables$name)
  numbered <- stem != variables$name &
    stem %in% stem[duplicated(stem)] &
    !variables$name %in% members$name
  variables$family <- members$family[match(variables$name, members$name)]
  variables$family[numbered] <- stem[numbered]

  readable <- readable_names(year)
  variables$name_readable <- unname(readable[variables$name])

  response <- values[values$value_type != "nonresponse", ]
  variables$value_scheme <- vapply(
    variables$name,
    function(name) {
      rows <- response$name == name
      value_scheme(response$value_num[rows], response$label_clean[rows])
    },
    character(1),
    USE.NAMES = FALSE
  )
  variables$has_nonresponse <- variables$name %in%
    c(
      values$name[values$value_type == "nonresponse"],
      names(unlabelled_reserved(year))
    )
  variables$label_source <- dplyr::case_when(
    variables$name %in% spss_only_labels(year)$name ~ "workbook_and_spss",
    variables$name %in% values$name ~ "workbook",
    .default = "none"
  )
  variables
}

# How a column codes its answers, read from the label text rather than the
# codes, because yes/no is 0/1 on most columns but 1/2 on a few. A column
# with fewer than two labelled answers, such as AGE with only its top code,
# holds plain values.
value_scheme <- function(codes, labels) {
  key <- paste(codes, tolower(labels), sep = "=")
  if (setequal(key, c("0=no", "1=yes"))) {
    return("yes_no_01")
  }
  if (
    all(c("1=yes", "2=no") %in% key) &&
      all(key %in% c("1=yes", "2=no", "77=unsure"))
  ) {
    return("yes_no_12")
  }
  if (length(key) >= 2L) "categorical" else "unlabelled"
}

#' @importFrom rlang .data .env
NULL
