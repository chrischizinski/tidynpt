#' List National Participation Tracker releases
#'
#' @return A tibble with one row per participation year, field dates, and
#'   links to NORC's project page, public-use archive, and report.
#'   `archive_md5` is the MD5 checksum of the official archive, used to
#'   verify downloads and the package cache. The
#'   remaining columns name the release's default data file and codebook
#'   within the archive, and the source variables that [estimate_tracker()]
#'   uses for fishing participation and first-time fishing.
#' @export
#' @examples
#' tracker_releases()
tracker_releases <- function() {
  source <- "https://www.norc.org"
  tibble::tibble(
    year = 2025L,
    field_start = as.Date("2026-06-16"),
    field_end = as.Date("2026-07-13"),
    project_url = paste0(
      source,
      "/research/projects/national-participation-tracker-fishing-hunting-wildlife-watching.html"
    ),
    archive_url = paste0(
      source,
      "/content/dam/norc-org/datasets/NORC_TRACKER_PUF_2026.zip"
    ),
    report_url = paste0(
      source,
      "/content/dam/norc-org/pdf2026/",
      "2025-National-Participation-Tracker-Report_final_112026.pdf"
    ),
    archive_md5 = "3c06b31277a4e7912c2242ca97d1dc8c",
    data_file = "NORC_TRACKER_PUF_2026.sav",
    codebook_file = "NORC_TRACKER_PUF_2026_CODEBOOK.xlsx",
    fished_variable = "USFISH",
    first_time_variable = "FISHFIRST25"
  )
}

tracker_release <- function(year = NULL) {
  releases <- tracker_releases()
  year <- year %||% max(releases$year)
  index <- match(year, releases$year)
  if (length(index) != 1L || is.na(index)) {
    cli::cli_abort(
      c(
        "{.arg year} must be a single supported participation year.",
        "i" = "Available years: {.val {releases$year}}."
      ),
      call = rlang::caller_env()
    )
  }
  releases[index, ]
}

# Codes NORC stores without a value label that can't be real values, so
# reserved = "na" treats them as nonresponse. In 2025, OBSERVE_TRIPS holds
# 999 on 188 rows; every other value is at most 365, and keeping 999 more
# than doubles the weighted mean number of trips.
unlabelled_reserved <- function(year) {
  switch(as.character(year), "2025" = list(OBSERVE_TRIPS = 999), list())
}

# Codes the SPSS file labels but the codebook workbook leaves out. In 2025,
# six 0/1 columns label 99 as nonresponse only in the SPSS file, so
# get_tracker() turns 99 into NA there while the workbook shows no 99. No
# row holds 99 in these columns.
spss_only_labels <- function(year) {
  labels <- switch(
    as.character(year),
    "2025" = tibble::tibble(
      name = c("W_LOC_DK", "BGHUNT", "SMHUNT", "MBHUNT", "OAHUNT", "H_LOC_DK"),
      value = "99",
      value_label = "99 - DON'T KNOW/SKIPPED/REFUSED"
    )
  )
  labels %||%
    tibble::tibble(
      name = character(),
      value = character(),
      value_label = character()
    )
}

unlabelled_to_na <- function(data, year, call = rlang::caller_env()) {
  codes <- unlabelled_reserved(year)
  for (name in names(codes)) {
    column <- tracker_columns(data, name, year, call = call)
    if (!is.na(column)) {
      x <- data[[column]]
      x[unclass(x) %in% codes[[name]]] <- NA
      data[[column]] <- x
    }
  }
  data
}

# Questionnaire sections as contiguous runs of the data file, which NORC
# orders by questionnaire. Name prefixes can't define them: 158 columns,
# such as FWTRIPS and BGHUNT, have none. Each row gives a section's first
# position; it runs to the next section.
tracker_sections <- function(year) {
  switch(
    as.character(year),
    "2025" = tibble::tibble(
      section = c(
        "sample",
        "demographics",
        "participation",
        "wildlife_watching",
        "fishing",
        "hunting",
        "archery_shooting",
        "identity",
        "interest"
      ),
      first = c(1L, 10L, 24L, 84L, 163L, 285L, 403L, 481L, 489L)
    )
  )
}

# Readable column names, written by hand from NORC's labels and kept in
# inst/extdata/readable_names_<year>.csv. Returns a character vector of
# readable names named by NORC's names, or an empty one.
readable_names <- function(year) {
  path <- system.file(
    "extdata",
    paste0("readable_names_", year, ".csv"),
    package = "tidynpt"
  )
  if (!nzchar(path)) {
    return(character())
  }
  map <- readr::read_csv(path, col_types = "cc")
  rlang::set_names(map$readable, map$variable)
}
