#' Estimate fishing participation counts
#'
#' @param data A tibble of person records from [get_tracker()], optionally
#'   grouped with [dplyr::group_by()]. Keep the `PERSONID`, `AGE`, `PERWGT`,
#'   and relevant fishing response columns. Use SPSS, Stata, or SAS data for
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
  required <- c("PERSONID", "AGE", "PERWGT", response)
  missing <- setdiff(required, names(data))
  if (length(missing) > 0L) {
    cli::cli_abort(c(
      "The data is missing columns required for {.val {measure}}.",
      "x" = "Missing columns: {.field {missing}}.",
      "i" = "Include these columns when importing with {.fn get_tracker}."
    ))
  }
  if (anyNA(data$PERSONID) || anyDuplicated(data$PERSONID) > 0L) {
    cli::cli_abort(c(
      "{.field PERSONID} must be present and unique for each row.",
      "i" = "Check for missing IDs or joins that produce multiple rows per person."
    ))
  }
  if (
    !is.numeric(data$PERWGT) ||
      any(!is.finite(data$PERWGT) | data$PERWGT < 0)
  ) {
    cli::cli_abort(c(
      "{.field PERWGT} must contain finite, nonnegative case weights.",
      "i" = "Use the case weights from the original person records."
    ))
  }
  if (
    !is.numeric(data$AGE) ||
      !is.numeric(data[[response]]) ||
      any(!data[[response]] %in% c(0, 1, 99, NA_real_))
  ) {
    cli::cli_abort(
      c(
        "{.field AGE} or {.field {response}} contains invalid response data.",
        "i" = "Use numeric age and the original response codes (0, 1, 99, or NA).",
        "i" = "Import SPSS, Stata, or SAS data with {.fn get_tracker} and {.code values = \"labelled\"} or {.code \"codes\"}."
      )
    )
  }

  if (min_age == 16L) {
    data <- dplyr::filter(data, .data$AGE >= 16, .data$AGE <= 90)
  }
  data |>
    dplyr::summarise(
      estimate = sum(.data$PERWGT[.data[[response]] %in% 1]),
      sample_n = dplyr::n(),
      n_eff = sum(.data$PERWGT)^2 / sum(.data$PERWGT^2),
      deff = .data$sample_n / .data$n_eff,
      affirmative_n = sum(.data[[response]] %in% 1),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      year = release$year,
      measure = .env$measure,
      min_age = as.integer(.env$min_age)
    )
}
