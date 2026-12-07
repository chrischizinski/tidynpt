#' List check-all question families
#'
#' A check-all question, such as "Which of these fish did you fish for?",
#' is stored as one yes/no column per option. A refusal column, named
#' `*_REF`, marks respondents who refused the whole question. NORC codes
#' every option of a refused question `0`, the same as an option that was
#' not chosen. NORC publishes no list of these families. The package builds
#' one from the release file: each refusal column follows its options, and
#' the options were asked of the same respondents.
#'
#' NORC's variable label for `INT_REF` describes the identity question, but
#' its position and responses place it with the `INT_*` interest items.
#'
#' @inheritParams get_tracker
#' @return A tibble with one row per option: `family`, `refused` (the
#'   refusal column), `item` (the option column), and `unsure`, `TRUE` for
#'   options such as `TS_RANGE_DK` that record an "Unsure" answer rather
#'   than a choice. Items include "none" and "other" options.
#' @seealso [tracker_recode_check_all()]
#' @export
tracker_check_all <- function(year = NULL) {
  release <- tracker_release(year)
  path <- system.file(
    "extdata",
    paste0("check_all_", release$year, ".csv"),
    package = "tidynpt"
  )
  if (!nzchar(path)) {
    cli::cli_abort(
      "The package has no check-all families for {.val {release$year}}."
    )
  }
  readr::read_csv(
    path,
    col_types = readr::cols(
      family = "c",
      refused = "c",
      item = "c",
      unsure = "l"
    )
  )
}

#' Set unanswered check-all options to `NA`
#'
#' NORC codes every option of a check-all question `0` when the respondent
#' refused it or answered "Unsure", the same as an option not chosen. Those
#' rows read as "chose none of these" and pull the share choosing each
#' option toward zero. This function sets the options to `NA` on those rows,
#' so `mean()` and other summaries leave them out.
#'
#' A row counts as unanswered when the family's refusal column (`*_REF`) is
#' `1` or, with `unsure = "na"`, its "Unsure" column (`*_DK`) is `1`. These
#' two columns are kept as the record of who refused or was unsure. In 2025,
#' `W_LOC`, `H_LOC`, and `TS_RANGE` have an "Unsure" column.
#'
#' A row is left unchanged when it is unanswered and also chooses an option,
#' because the choice is an answer. In 2025 this happens on 13 rows of the
#' `BOAT` family, and a warning reports such rows.
#'
#' The race question has no refusal column. NORC's `RACE` column instead
#' records whether any of `RACE1`-`RACE6` was chosen, and where it is `0`
#' those six options are set to `NA`. In 2025 that is 37 rows, 28 of them
#' children aged 6 to 17 and the rest of unknown age; `SCRACE` already
#' codes them as nonresponse.
#'
#' Run this before [tracker_as_factor()] or summaries of option columns.
#' Families are listed by [tracker_check_all()].
#'
#' @param data A tibble from [get_tracker()], with NORC's, lower-case, or
#'   readable column names and values as labelled codes, plain codes, factors, or
#'   NORC's CSV text. Only families whose refusal column, or `RACE` for the
#'   race options, is present are changed.
#' @param unsure How to treat an "Unsure" answer. `"na"`, the default,
#'   sets the family's options to `NA`, as for a refusal. `"keep"` leaves
#'   them as coded.
#' @inheritParams get_tracker
#' @return `data` with the options of unanswered questions set to `NA`.
#' @export
#' @examples
#' \dontrun{
#' get_tracker(variables = starts_with("INT_")) |>
#'   tracker_recode_check_all() |>
#'   dplyr::summarise(dplyr::across(INT_WW:INT_NONE, \(x) mean(x, na.rm = TRUE)))
#' }
tracker_recode_check_all <- function(
  data,
  unsure = c("na", "keep"),
  year = NULL
) {
  unsure <- rlang::arg_match(unsure)
  families <- tracker_check_all(year)
  conflicts <- character()
  missing <- character()

  for (family in unique(families$family)) {
    rows <- families[families$family == family, ]
    columns <- tracker_columns(data, c(rows$refused[[1]], rows$item), year)
    refused_column <- columns[[1]]
    items <- columns[-1]
    present <- !is.na(items)
    if (!any(present)) {
      next
    }
    if (is.na(refused_column)) {
      missing <- c(missing, rows$refused[[1]])
      next
    }

    unanswered <- is_yes(data[[refused_column]])
    markers <- rows$unsure
    if (unsure == "na" && any(markers)) {
      if (all(present[markers])) {
        unanswered <- unanswered |
          Reduce(`|`, lapply(data[items[markers]], is_yes))
      } else {
        missing <- c(missing, rows$item[markers & !present])
      }
    }
    recoded <- recode_unanswered(
      data,
      family,
      unanswered,
      items[present & !markers]
    )
    data <- recoded$data
    conflicts <- c(conflicts, recoded$conflict)
  }

  # Questions whose answered flag is a column of its own, such as RACE,
  # which is 1 when any of RACE1-RACE6 was chosen.
  flags <- answered_flags(tracker_release(year)$year)
  for (family in names(flags)) {
    columns <- tracker_columns(data, c(family, flags[[family]]), year)
    items <- columns[-1]
    if (all(is.na(items))) {
      next
    }
    if (is.na(columns[[1]])) {
      missing <- c(missing, family)
      next
    }
    flag <- data[[columns[[1]]]]
    recoded <- recode_unanswered(
      data,
      family,
      !is.na(flag) & !is_yes(flag),
      items[!is.na(items)]
    )
    data <- recoded$data
    conflicts <- c(conflicts, recoded$conflict)
  }

  if (length(conflicts) > 0L) {
    cli::cli_warn(c(
      "Some rows refuse or answer \"Unsure\" and also choose an option.",
      "i" = "These rows were left unchanged: {conflicts}."
    ))
  }
  if (length(missing) > 0L) {
    cli::cli_warn(c(
      "Some unanswered check-all options were kept as coded.",
      "x" = "Missing columns: {.field {missing}}.",
      "i" = "Include these columns when importing with {.fn get_tracker}."
    ))
  }
  data
}

# Sets a family's options to NA on unanswered rows, except rows that also
# chose an option, which are reported as a conflict.
recode_unanswered <- function(data, family, unanswered, options) {
  chose <- Reduce(`|`, lapply(data[options], is_yes), FALSE)
  conflict <- unanswered & chose
  recode <- unanswered & !conflict
  for (option in options) {
    data[[option]][recode] <- NA
  }
  n <- sum(conflict)
  list(
    data = data,
    conflict = if (n > 0L) {
      paste0(family, " (", n, if (n == 1L) " row)" else " rows)")
    }
  )
}

# Check-all questions without a refusal column, whose options NORC
# summarises in a yes/no column: 0 means no option was chosen. In 2025,
# RACE is 0 on exactly the 37 rows where every RACE1-RACE6 is 0, and
# SCRACE codes those rows as nonresponse.
answered_flags <- function(year) {
  switch(
    as.character(year),
    "2025" = list(RACE = paste0("RACE", 1:6)),
    list()
  )
}

# TRUE where a yes/no column is yes, whether it holds codes, labelled
# codes, factors, or the label text of NORC's CSV.
is_yes <- function(x) {
  if (is.factor(x) || is.character(x)) {
    return(sub(code_prefix, "", as.character(x)) %in% "Yes")
  }
  unclass(x) %in% 1
}
