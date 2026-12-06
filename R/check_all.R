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
#' @seealso [tracker_recode_refusals()]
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

#' Set the options of refused check-all questions to `NA`
#'
#' NORC codes every option of a refused check-all question `0`, so a
#' refusal reads as "chose none of these" and pulls the share choosing each
#' option toward zero. This function sets the options to `NA` on rows where
#' the family's refusal column is `1`, so `mean()` and other summaries leave
#' those respondents out. The refusal column itself is kept.
#'
#' A row is left unchanged when it marks a refusal and also chooses an
#' option, because the choice is an answer. In 2025 this happens on 13 rows
#' of `BOAT_REF`, and a warning reports such rows. An "Unsure" option, such
#' as `TS_RANGE_DK`, is not a choice, so it is set to `NA` with the rest.
#'
#' Run this before [tracker_as_factor()] or [estimate_tracker()] summaries
#' of option columns. Families are listed by [tracker_check_all()].
#'
#' @param data A tibble from [get_tracker()], with NORC's or lower-case
#'   column names and values as labelled codes, plain codes, or factors.
#'   Only families whose refusal column is present are changed.
#' @inheritParams get_tracker
#' @return `data` with the options of refused questions set to `NA`.
#' @export
#' @examples
#' \dontrun{
#' get_tracker(variables = starts_with("INT_")) |>
#'   tracker_recode_refusals() |>
#'   dplyr::summarise(dplyr::across(INT_WW:INT_NONE, \(x) mean(x, na.rm = TRUE)))
#' }
tracker_recode_refusals <- function(data, year = NULL) {
  families <- tracker_check_all(year)
  conflicts <- character()
  unrecoded <- character()

  for (family in unique(families$family)) {
    rows <- families[families$family == family, ]
    columns <- tracker_columns(data, c(rows$refused[[1]], rows$item))
    refused_column <- columns[[1]]
    items <- columns[-1]
    present <- !is.na(items)
    if (!any(present)) {
      next
    }
    if (is.na(refused_column)) {
      unrecoded <- c(unrecoded, rows$refused[[1]])
      next
    }

    refused <- is_yes(data[[refused_column]])
    choices <- items[present & !rows$unsure]
    chose <- Reduce(`|`, lapply(data[choices], is_yes), FALSE)
    conflict <- refused & chose
    if (any(conflict)) {
      conflicts <- c(
        conflicts,
        paste0(
          refused_column,
          " (",
          sum(conflict),
          if (sum(conflict) == 1L) " row)" else " rows)"
        )
      )
    }
    recode <- refused & !conflict
    for (item in items[present]) {
      data[[item]][recode] <- NA
    }
  }

  if (length(conflicts) > 0L) {
    cli::cli_warn(c(
      "Some rows mark a refusal and also choose an option.",
      "i" = "These rows were left unchanged: {conflicts}."
    ))
  }
  if (length(unrecoded) > 0L) {
    cli::cli_warn(c(
      "Options of some check-all questions were kept as coded.",
      "x" = "Missing refusal columns: {.field {unrecoded}}.",
      "i" = "Include these columns when importing with {.fn get_tracker}."
    ))
  }
  data
}

# TRUE where a yes/no column is yes, whether it holds codes, labelled
# codes, factors, or the label text of NORC's CSV.
is_yes <- function(x) {
  if (is.factor(x) || is.character(x)) {
    return(sub(code_prefix, "", as.character(x)) %in% "Yes")
  }
  unclass(x) %in% 1
}
