#' Remove downloaded tracker archives
#'
#' Deletes archives that [get_tracker()] and [tracker_codebook()] saved in
#' the package cache. The next call without `path` downloads a fresh copy.
#'
#' @return Invisibly, the paths of the removed files.
#' @export
tracker_clear_cache <- function() {
  cache <- tools::R_user_dir("tidynpt", "cache")
  files <- list.files(cache, full.names = TRUE)
  unlink(files)
  cli::cli_inform(
    "Removed {length(files)} cached file{?s} from {.path {cache}}."
  )
  invisible(files)
}
