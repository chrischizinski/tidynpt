#' Estimate fishing participation counts
#'
#' @param data A tibble of person records from [get_tracker()], optionally
#'   grouped with [dplyr::group_by()]. Keep the `PERSONID`, `AGE`, `PERWGT`,
#'   and relevant fishing response columns, named as NORC names them, in
#'   lower case, or with readable names, as from `get_tracker(names = )`. Use SPSS, Stata, or SAS data for
#'   estimation. NORC's CSV contains response labels as strings.
#' @param measure A fishing measure. Use `"fished"` for participation in the
#'   release year or `"first_time"` for first-time participation in that year.
#' @param min_age Minimum age, either 6 or 16. All released person records
#'   are eligible for the 6+ universe, including children with unknown
#'   exact age. The 16+ universe uses known ages.
#' @param year Participation year of `data`. It sets the source variables
#'   for `measure` and the `year` column of the result. Omit to use the
#'   latest known release.
#'
#' @return An ungrouped tibble with one row per group and a weighted count
#'   of affirmative responses, plus the number of eligible sampled records
#'   and affirmative responses. The point estimate uses NORC's case weight.
#'
#'   `n_eff` is Kish's effective sample size for the eligible records,
#'   `sum(PERWGT)^2 / sum(PERWGT^2)`. It equals `sample_n` when weights are
#'   equal and falls further below it as weights become more variable. Use it
#'   to flag groups too thin to support a reliable estimate. It is not a
#'   standard error: it reflects weighting alone and ignores NORC's TrueNorth
#'   calibration and the clustering of children within households. The
#'   release supplies no replicate weights or design variables, so design-based
#'   uncertainty cannot be calculated.
#'
#'   `deff` is the design effect from weighting, `sample_n / n_eff`, which
#'   equals `1 + CV^2` of the weights. A value of 2 means the weights cost
#'   half the sample. It shares the limits of `n_eff`. The
#'   [weighted analysis article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.html)
#'   shows how to compute standard errors with srvyr and why to read them
#'   with care.
#' @export
estimate_tracker <- function(
  data,
  measure = c("fished", "first_time"),
  min_age = 6L,
  year = NULL
) {
  measure <- match.arg(measure)
  release <- tracker_release(year)
  if (!rlang::is_scalar_integerish(min_age) || !min_age %in% c(6L, 16L)) {
    cli::cli_abort("{.arg min_age} must be either {.val 6} or {.val 16}.")
  }

  response <- switch(
    measure,
    fished = release$fished_variable,
    first_time = release$first_time_variable
  )
  columns <- tracker_columns(
    data,
    c("PERSONID", "AGE", "PERWGT", response),
    release$year
  )
  missing <- names(columns)[is.na(columns)]
  if (length(missing) > 0L) {
    cli::cli_abort(c(
      "The data is missing columns required for {.val {measure}}.",
      "x" = "Missing columns: {.field {missing}}.",
      "i" = "Include these columns when importing with {.fn get_tracker}."
    ))
  }
  id <- columns[["PERSONID"]]
  age <- columns[["AGE"]]
  weight <- columns[["PERWGT"]]
  answer <- columns[[response]]
  if (anyNA(data[[id]]) || anyDuplicated(data[[id]]) > 0L) {
    cli::cli_abort(c(
      "{.field {id}} must be present and unique for each row.",
      "i" = "Check for missing IDs or joins that produce multiple rows per person."
    ))
  }
  if (
    !is.numeric(data[[weight]]) ||
      any(!is.finite(data[[weight]]) | data[[weight]] < 0)
  ) {
    cli::cli_abort(c(
      "{.field {weight}} must contain finite, nonnegative case weights.",
      "i" = "Use the case weights from the original person records."
    ))
  }
  if (
    !is.numeric(data[[age]]) ||
      !is.numeric(data[[answer]]) ||
      any(!data[[answer]] %in% c(0, 1, 99, NA_real_))
  ) {
    cli::cli_abort(
      c(
        "{.field {age}} or {.field {answer}} contains invalid response data.",
        "i" = "Use numeric age and the original response codes (0, 1, 99, or NA).",
        "i" = "Import SPSS, Stata, or SAS data with {.fn get_tracker} and {.code values = \"labelled\"} or {.code \"codes\"}."
      )
    )
  }

  if (min_age == 16L) {
    data <- dplyr::filter(data, .data[[age]] >= 16, .data[[age]] <= 90)
  }
  data |>
    dplyr::summarise(
      estimate = sum(.data[[weight]][.data[[answer]] %in% 1]),
      sample_n = dplyr::n(),
      n_eff = sum(.data[[weight]])^2 / sum(.data[[weight]]^2),
      deff = .data$sample_n / .data$n_eff,
      affirmative_n = sum(.data[[answer]] %in% 1),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      year = release$year,
      measure = .env$measure,
      min_age = as.integer(.env$min_age)
    )
}

# Finds each source column under NORC's name, the lower-case name, or the
# readable name that get_tracker(names = ...) returns. Returns NA for a
# missing column.
tracker_columns <- function(data, source, year, call = rlang::caller_env()) {
  force(call)
  readable <- readable_names(tracker_release(year)$year)
  vapply(
    source,
    function(name) {
      spellings <- unique(c(name, tolower(name), readable[name]))
      present <- intersect(spellings, names(data))
      if (length(present) > 1L) {
        cli::cli_abort(
          c(
            "The data has both {.field {present[[1]]}} and {.field {present[[2]]}}.",
            "i" = "Keep one of them so the estimate uses a known column."
          ),
          call = call
        )
      }
      if (length(present) == 0L) NA_character_ else present
    },
    character(1)
  )
}
