#' Read NORC's public-use codebook
#'
#' @inheritParams get_tracker
#' @param table Return one row per source variable (`"variables"`) or per
#'   response code within a source variable (`"values"`).
#' @return A tibble. Response codes are returned as character strings.
#' @export
tracker_codebook <- function(
  year = NULL,
  path = NULL,
  table = c("variables", "values")
) {
  table <- match.arg(table)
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
    return(tibble::tibble(
      name = data[["Variable"]],
      label = data[["Label"]],
      position = as.integer(data[["Position"]])
    ))
  }

  readxl::read_excel(path, sheet = "Codebook", col_types = "text") |>
    dplyr::transmute(
      name = .data$Variable,
      value = .data$Value,
      value_label = .data[["Value Label"]]
    ) |>
    tidyr::fill("name") |>
    dplyr::filter(!is.na(.data$value))
}

#' @importFrom rlang .data .env
NULL
