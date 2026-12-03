#' Browse National Participation Tracker variables
#'
#' @inheritParams get_tracker
#' @return A tibble with one row per source variable and columns for its
#'   name, embedded label, and storage type. Labels absent from the source
#'   file are returned as missing values.
#' @export
load_tracker_variables <- function(year = NULL, path = NULL, member = NULL) {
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
