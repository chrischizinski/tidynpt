#' Search tracker variables
#'
#' Finds variables whose name or question text matches a pattern, using
#' NORC's codebook. It reads only the codebook, not the data.
#'
#' @inheritParams get_tracker
#' @param pattern A regular expression, matched without regard to case.
#' @param include_values Also match response labels, such as `"Southeast"`.
#' @return A tibble of matching rows from the variables table of
#'   [tracker_codebook()]: `name`, `label`, `position`, `label_short`,
#'   `section`, and `family`.
#' @export
#' @examples
#' \dontrun{
#' tracker_lookup("fish")
#' tracker_lookup("first time")
#' tracker_lookup("trout", include_values = TRUE)
#' }
tracker_lookup <- function(
  pattern,
  year = NULL,
  path = NULL,
  include_values = FALSE
) {
  if (!rlang::is_string(pattern) || !nzchar(pattern)) {
    cli::cli_abort("{.arg pattern} must be a single nonempty string.")
  }
  if (!rlang::is_bool(include_values)) {
    cli::cli_abort(
      "{.arg include_values} must be {.code TRUE} or {.code FALSE}."
    )
  }
  variables <- tracker_codebook(year = year, path = path)
  matches <- function(text) grepl(pattern, text, ignore.case = TRUE)
  found <- matches(variables$name) | matches(variables$label)
  if (include_values) {
    values <- tracker_codebook(year = year, path = path, table = "values")
    found <- found |
      variables$name %in% values$name[matches(values$label_clean)]
  }
  variables[found, ]
}
