#' Browse National Participation Tracker variables
#'
#' This function is deprecated. Use [tracker_codebook()] for variable names
#' and question text, or [tracker_lookup()] to search them. Both read NORC's
#' codebook instead of the whole data file.
#'
#' @inheritParams get_tracker
#' @return A tibble with one row per source variable and columns for its
#'   name, embedded label, and storage type. Labels absent from the source
#'   file are returned as missing values.
#' @export
load_tracker_variables <- function(year = NULL, path = NULL, member = NULL) {
  lifecycle::deprecate_warn(
    "0.0.0.9000",
    "load_tracker_variables()",
    "tracker_codebook()",
    details = "Use `tracker_lookup()` to search variables."
  )
  data <- get_tracker(year = year, path = path, member = member)
  tibble::tibble(
    name = names(data),
    label = vapply(
      data,
      \(column) attr(column, "label", exact = TRUE) %||% NA_character_,
      character(1),
      USE.NAMES = FALSE
    ),
    type = vapply(data, typeof, character(1), USE.NAMES = FALSE)
  )
}

#' @importFrom rlang %||%
NULL
