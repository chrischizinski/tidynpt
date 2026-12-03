#' Read National Participation Tracker microdata
#'
#' @param year Participation year. Omit to use the latest known release.
#' @param path Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit
#'   to use the cached archive or download it from NORC.
#' @param variables Optional tidyselect expression for source columns.
#' @param member Exact archive member path. Required when the ZIP contains
#'   more than one supported data file and no release default matches.
#'   The 2025 release defaults to the labeled SPSS file.
#' @return A tibble with the source file's rows and column names. SPSS
#'   variable labels, value labels, and user-defined missing codes are
#'   retained when present. CSV column types are inferred across all rows.
#' @export
get_tracker <- function(
  year = NULL,
  path = NULL,
  variables = NULL,
  member = NULL
) {
  path <- tracker_path(year, path)
  extension <- tolower(tools::file_ext(path))

  if (extension == "zip") {
    member <- tracker_member(path, member)
    directory <- tempfile("tidynpt-")
    on.exit(unlink(directory, recursive = TRUE), add = TRUE)
    path <- extract_tracker_file(path, member, directory)
  } else if (!is.null(member)) {
    cli::cli_abort(c(
      "{.arg member} applies only to ZIP archives.",
      "i" = "Omit {.arg member} when opening a data file directly."
    ))
  }

  extension <- tolower(tools::file_ext(path))
  data <- switch(
    extension,
    csv = readr::read_csv(
      path,
      guess_max = Inf,
      show_col_types = FALSE,
      name_repair = "check_unique"
    ),
    dta = haven::read_dta(path, .name_repair = "check_unique"),
    sas7bdat = haven::read_sas(path, .name_repair = "check_unique"),
    sav = haven::read_sav(path, user_na = TRUE, .name_repair = "check_unique"),
    zsav = haven::read_sav(path, user_na = TRUE, .name_repair = "check_unique"),
    cli::cli_abort(c(
      "Unsupported tracker data file {.file {path}}.",
      "i" = "Use a ZIP, CSV, SAV, ZSAV, DTA, or SAS7BDAT file."
    ))
  )

  variables <- rlang::enquo(variables)
  if (rlang::quo_is_null(variables)) {
    return(data)
  }
  selected <- tidyselect::eval_select(variables, data, allow_rename = FALSE)
  data[unname(selected)]
}

tracker_path <- function(year, path) {
  releases <- tracker_releases()
  if (is.null(year)) {
    year <- max(releases$year)
  }
  index <- match(year, releases$year)
  if (length(index) != 1L || is.na(index)) {
    cli::cli_abort(c(
      "{.arg year} must be a single supported participation year.",
      "i" = "Available years: {.val {releases$year}}."
    ))
  }

  if (!is.null(path)) {
    if (!rlang::is_string(path) || !nzchar(path)) {
      cli::cli_abort("{.arg path} must be a single nonempty file path.")
    }
    if (!file.exists(path) || dir.exists(path)) {
      cli::cli_abort(c(
        "{.arg path} must point to an existing local file.",
        "x" = "Cannot open {.file {path}} as a file.",
        "i" = "Supply the path to the downloaded ZIP or a supported data file."
      ))
    }
    return(path)
  }

  archive_url <- releases$archive_url[[index]]
  cache <- tools::R_user_dir("tidynpt", "cache")
  path <- file.path(cache, basename(archive_url))
  if (file.exists(path)) {
    return(path)
  }

  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  staged <- tempfile(tmpdir = cache, fileext = ".zip")
  on.exit(unlink(staged), add = TRUE)
  tryCatch(
    {
      status <- utils::download.file(
        archive_url,
        staged,
        mode = "wb",
        quiet = TRUE
      )
      if (status != 0L) {
        cli::cli_abort("The download returned status {.val {status}}.")
      }
      if (length(tracker_members(staged)) == 0L) {
        cli::cli_abort("The downloaded ZIP contains no supported data files.")
      }
    },
    error = function(error) {
      cli::cli_abort(
        c(
          "Couldn't download a usable NORC archive for {.val {year}}.",
          "i" = "Source: {.url {archive_url}}.",
          "i" = "If you have the ZIP, supply its local file path with {.arg path}."
        ),
        parent = error
      )
    }
  )
  if (!file.rename(staged, path) && !file.exists(path)) {
    cli::cli_abort(c(
      "Couldn't save the NORC archive to {.file {path}}.",
      "i" = "Check cache directory permissions or supply a local ZIP with {.arg path}."
    ))
  }
  path
}

tracker_zip_entries <- function(path) {
  tryCatch(
    utils::unzip(path, list = TRUE)$Name,
    error = function(error) {
      cli::cli_abort(
        c(
          "Couldn't open {.file {basename(path)}} as a ZIP archive.",
          "i" = "Check that the ZIP is intact or download a fresh copy from NORC."
        ),
        parent = error
      )
    }
  )
}

tracker_members <- function(path) {
  members <- tracker_zip_entries(path)
  supported <- grepl(
    "\\.(csv|sav|zsav|dta|sas7bdat)$",
    members,
    ignore.case = TRUE
  )
  members[supported & !grepl("(^|/)__MACOSX/", members)]
}

tracker_member <- function(path, member) {
  members <- tracker_members(path)
  if (length(members) == 0L) {
    cli::cli_abort(c(
      "No supported data files could be listed in {.file {basename(path)}}.",
      "i" = "Use a valid ZIP containing a CSV, SAV, ZSAV, DTA, or SAS7BDAT file."
    ))
  }
  if (is.null(member)) {
    default <- "NORC_TRACKER_PUF_2026.sav"
    if (sum(members == default) == 1L) {
      return(default)
    }
    if (length(members) == 1L) {
      return(members[[1L]])
    }
    cli::cli_abort(c(
      "The ZIP contains multiple supported data files.",
      "i" = "Set {.arg member} to an exact archive member: {.file {members}}."
    ))
  }
  if (!rlang::is_string(member) || sum(members == member) != 1L) {
    cli::cli_abort(c(
      "{.arg member} must uniquely identify a supported archive file.",
      "i" = "Choose one of these archive members: {.file {unique(members)}}."
    ))
  }
  member
}

extract_tracker_file <- function(path, member, directory) {
  dir.create(directory)
  extracted <- utils::unzip(
    path,
    files = member,
    exdir = directory,
    junkpaths = TRUE
  )
  if (length(extracted) != 1L || !file.exists(extracted)) {
    cli::cli_abort(c(
      "Couldn't extract {.file {member}} from {.file {path}}.",
      "i" = "Check that the archive is intact and the temporary directory is writable."
    ))
  }
  extracted
}
