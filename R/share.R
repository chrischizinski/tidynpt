#' Weighted share of people who answered yes
#'
#' Use inside [dplyr::summarise()] to estimate a participation rate, such as
#' the share of people who fished, for the whole data or for each group.
#'
#' The denominator is everyone in `answer`, including people who didn't
#' answer. NORC's published totals count them among the population but not
#' among participants, and [estimate_tracker()] does the same. To get the
#' share among people who answered, filter out the `NA`s first.
#'
#' The result is a point estimate. The release has no replicate weights or
#' design variables, so it has no standard error; the
#' [weighted analysis article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.html)
#' shows how to get an approximate one with srvyr.
#'
#' @param answer A yes/no column: codes where `1` means yes, as
#'   [get_tracker()] returns them by default, or a logical vector such as
#'   `fish_2025 %in% 1 | hunt_2025 %in% 1`. Codes `0` and `2` mean no,
#'   covering both of NORC's yes/no codings, and `99` and `NA` mean no
#'   answer. Answer labels, such as from `get_tracker(values = "labels")`,
#'   are refused, because none of them would count as yes.
#' @param weight Case weights, usually `PERWGT` (`weight` with readable
#'   names).
#'
#' @return A single number between 0 and 1.
#' @seealso [estimate_tracker()] for weighted counts of anglers.
#' @export
#' @examples
#' people <- tibble::tibble(
#'   fish_2025 = c(1, 0, 1, NA),
#'   hunt_2025 = c(0, 0, 1, 0),
#'   weight = c(100, 300, 50, 50)
#' )
#'
#' people |>
#'   dplyr::summarise(
#'     fished = tracker_share(fish_2025, weight),
#'     fished_or_hunted = tracker_share(fish_2025 %in% 1 | hunt_2025 %in% 1, weight)
#'   )
tracker_share <- function(answer, weight) {
  if (is.logical(answer)) {
    yes <- answer %in% TRUE
  } else {
    if (!is.numeric(answer)) {
      cli::cli_abort(c(
        "{.arg answer} must be numeric response codes or logical.",
        "x" = "It is {.obj_type_friendly {answer}}.",
        "i" = "Use the codes {.fn get_tracker} returns by default, not {.code values = \"labels\"}."
      ))
    }
    other <- setdiff(unique(as.vector(answer)), c(0, 1, 2, 99, NA))
    if (length(other) > 0L) {
      cli::cli_abort(c(
        "{.arg answer} must be a yes/no question coded 1 for yes.",
        "x" = "It contains {cli::qty(length(other))}other code{?s}: {.val {sort(other)}}.",
        "i" = "Compare a categorical answer to the codes you want, such as {.code answer %in% c(1, 2)}."
      ))
    }
    yes <- answer %in% 1
  }
  if (
    !is.numeric(weight) ||
      length(weight) != length(answer) ||
      any(!is.finite(weight) | weight < 0)
  ) {
    cli::cli_abort(c(
      "{.arg weight} must contain one finite, nonnegative case weight per answer.",
      "i" = "Use the case weights from the original person records."
    ))
  }
  sum(weight[yes]) / sum(weight)
}
