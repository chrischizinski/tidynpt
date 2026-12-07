#' Read NORC's public-use codebook
#'
#' @inheritParams get_tracker
#' @param table Return one row per source variable (`"variables"`) or per
#'   response code within a source variable (`"values"`).
#' @return A tibble.
#'
#'   The variables table has one row per data column, with its name, NORC's
#'   full question text as `label`, and its position in the data file. The
#'   package adds four columns, inferred from the 2025 file rather than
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
#'
#'   The values table has one row per response code. `value` and
#'   `value_label` are NORC's code and label as published, with the code as
#'   text. The package adds three columns: `value_num`, the code as a number
#'   (`NA` if the code is not numeric); `value_type`, `"nonresponse"` for
#'   codes [get_tracker()] turns into `NA` by default and `"response"`
#'   otherwise; and `label_clean`, the label without NORC's code prefix, as
#'   [get_tracker()] returns it. Columns without value labels, such as day
#'   and trip counts, have no rows. So `OBSERVE_TRIPS` has none, although
#'   [get_tracker()] turns its unlabeled `999` into `NA`. In 2025 the workbook omits the
#'   nonresponse code of six columns that the SPSS file labels.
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

  if (table == "variables") {
    data <- readxl::read_excel(path, sheet = "Variable List")
    variables <- tibble::tibble(
      name = data[["Variable"]],
      label = data[["Label"]],
      position = as.integer(data[["Position"]])
    )
    return(describe_variables(variables, release$year))
  }

  readxl::read_excel(path, sheet = "Codebook", col_types = "text") |>
    dplyr::transmute(
      name = .data$Variable,
      value = .data$Value,
      value_label = .data[["Value Label"]]
    ) |>
    tidyr::fill("name") |>
    dplyr::filter(!is.na(.data$value)) |>
    dplyr::mutate(
      value_num = suppressWarnings(as.numeric(.data$value)),
      value_type = dplyr::if_else(
        grepl(reserved_label, .data$value_label, ignore.case = TRUE),
        "nonresponse",
        "response"
      ),
      label_clean = strip_prefix_text(.data$value_label, .data$value_num)
    )
}

label_tag <- "^\\[([^]]*)\\]"

describe_variables <- function(variables, year) {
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
  variables
}

#' @importFrom rlang .data .env
NULL
