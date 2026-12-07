#' Read National Participation Tracker microdata
#'
#' @param year Participation year. Omit to use the latest known release.
#' @param path Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit
#'   to use the cached archive or download it from NORC. A cached archive
#'   whose MD5 checksum differs from the release's `archive_md5` is
#'   downloaded again, and a download that doesn't match is rejected.
#' @param variables Optional tidyselect expression for source columns.
#' @param member Exact archive member path. Required when the ZIP contains
#'   more than one supported data file and no release default matches.
#'   Each release defaults to the `data_file` listed by [tracker_releases()];
#'   for 2025, the labeled SPSS file.
#' @param reserved How to return NORC's nonresponse codes. `"na"`, the
#'   default, replaces them with `NA` so that summaries such as `mean()` and
#'   `sum()` leave them out. `"keep"` returns the source codes unchanged.
#' @param values How to return labelled response columns. `"labelled"`,
#'   the default, keeps the numeric codes with their value labels attached.
#'   `"codes"` returns plain numbers, with labels available from
#'   [tracker_codebook()]. `"labels"` returns factors, as
#'   [tracker_as_factor()] describes.
#' @param names How to return column names. `"source"`, the default, keeps
#'   NORC's names, such as `PERSONID` and `USFISH`. `"lower"` returns them in
#'   lower case, such as `personid` and `usfish`. `"readable"` returns names
#'   written from NORC's question text, such as `person_id`, `fish_2025`,
#'   and `fish_barrier_low_fish`. The `name_readable` column of
#'   [tracker_codebook()] lists them. Write `variables` with the names you
#'   request. [estimate_tracker()] and [tracker_recode_check_all()] accept
#'   any of the three.
#' @return A tibble with the source file's rows and column names, named as
#'   set by `names`. Variable
#'   labels are retained when present. CSV column types are inferred across
#'   all rows, and CSV columns hold NORC's label text as stored.
#'
#'   Value labels drop the code prefix NORC writes into them, so `"1 - Yes"`
#'   becomes `"Yes"`. NORC's SPSS file cuts value labels at 60 characters.
#'   When the data come from the release ZIP, those labels are completed
#'   from the ZIP's codebook workbook.
#'
#'   With `reserved = "na"`, a value becomes `NA` when its value label marks
#'   it as nonresponse, such as `99 - DON'T KNOW/SKIPPED/REFUSED` in most
#'   2025 response columns and `999` in `AGE` and `TS_DISTANCE`. That value
#'   label is removed. In NORC's CSV, cells holding such a label become `NA`.
#'   SPSS user-defined missing codes also become `NA`. Other codes are kept,
#'   including `77 - Unsure`, the `AGE` top code `90`, and values in columns
#'   without value labels. The exception is `999` in `OBSERVE_TRIPS`, which
#'   NORC leaves unlabeled and does not document. It becomes `NA` in every
#'   file format, because no other value exceeds 365 trips a year. NORC's
#'   SAS data file has no value labels, so its other nonresponse codes are
#'   kept.
#'
#'   With `reserved = "keep"`, codes are returned as stored, and SPSS
#'   user-defined missing codes are retained with their `na_values`.
#' @export
get_tracker <- function(
  year = NULL,
  path = NULL,
  variables = NULL,
  member = NULL,
  reserved = c("na", "keep"),
  values = c("labelled", "codes", "labels"),
  names = c("source", "lower", "readable")
) {
  reserved <- rlang::arg_match(reserved)
  values <- rlang::arg_match(values)
  names <- rlang::arg_match(names)
  release <- tracker_release(year)
  path <- tracker_path(release, path)
  extension <- tolower(tools::file_ext(path))
  codebook <- NULL

  if (extension == "zip") {
    if (values != "codes") {
      codebook <- release_codebook(release, path)
    }
    member <- tracker_member(path, member, release$data_file)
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
  user_na <- reserved == "keep"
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
    sav = haven::read_sav(
      path,
      user_na = user_na,
      .name_repair = "check_unique"
    ),
    zsav = haven::read_sav(
      path,
      user_na = user_na,
      .name_repair = "check_unique"
    ),
    cli::cli_abort(c(
      "Unsupported tracker data file {.file {path}}.",
      "i" = "Use a ZIP, CSV, SAV, ZSAV, DTA, or SAS7BDAT file."
    ))
  )

  if (names != "source") {
    rename <- switch(
      names,
      lower = tolower,
      readable = readable_renamer(release$year)
    )
    unnamed <- names(data)[rename(names(data)) == names(data)]
    if (names == "readable" && length(unnamed) > 0L) {
      cli::cli_warn(c(
        "Some columns have no readable name and keep NORC's name.",
        "i" = "Columns: {.field {unnamed}}."
      ))
    }
    data <- rename_columns(data, rename, names)
    if (!is.null(codebook)) {
      codebook$name <- rename(codebook$name)
    }
  }

  variables <- rlang::enquo(variables)
  if (!rlang::quo_is_null(variables)) {
    selected <- tidyselect::eval_select(variables, data, allow_rename = FALSE)
    data <- data[unname(selected)]
  }
  if (!is.null(codebook)) {
    data <- complete_labels(data, codebook)
  }
  if (reserved == "na") {
    data[] <- lapply(data, reserved_to_na)
    data <- unlabelled_to_na(data, release$year)
  }
  data[] <- switch(
    values,
    labelled = lapply(data, strip_code_prefix),
    codes = lapply(data, haven::zap_labels, user_na = TRUE),
    labels = lapply(data, label_to_factor)
  )
  data
}

rename_columns <- function(data, rename, names, call = rlang::caller_env()) {
  renamed <- rename(names(data))
  clashes <- unique(renamed[duplicated(renamed)])
  if (length(clashes) > 0L) {
    style <- if (names == "lower") "Lower-case" else "Readable"
    cli::cli_abort(
      c(
        "{style} column names would not be unique.",
        "x" = "Clashing names: {.field {clashes}}.",
        "i" = "Use {.code names = \"source\"} for this file."
      ),
      call = call
    )
  }
  names(data) <- renamed
  data
}

# Columns without a readable name, such as a user's own columns, keep
# NORC's name.
readable_renamer <- function(year) {
  readable <- readable_names(year)
  function(source) {
    found <- source %in% names(readable)
    source[found] <- unname(readable[source[found]])
    source
  }
}

release_codebook <- function(release, archive) {
  members <- basename(tracker_zip_entries(archive))
  if (!release$codebook_file %in% members) {
    return(NULL)
  }
  tracker_codebook(year = release$year, path = archive, table = "values")
}

# NORC labels nonresponse as, for example, "99 - DON'T KNOW/SKIPPED/REFUSED".
# Matching the label text rather than the number leaves real values that
# share a code alone, such as an age of 99 or 77 days. The code prefix is
# optional so the rule also applies once prefixes have been removed.
reserved_label <- "^\\s*(-?\\d+\\s+-\\s+)?(DON.T KNOW/)?SKIPPED/REFUSED\\s*$"

reserved_to_na <- function(x) {
  if (is.character(x)) {
    x[grepl(reserved_label, x, ignore.case = TRUE)] <- NA_character_
    return(x)
  }
  labels <- attr(x, "labels", exact = TRUE)
  is_reserved <- grepl(reserved_label, names(labels), ignore.case = TRUE)
  if (!any(is_reserved)) {
    return(x)
  }
  x[x %in% labels[is_reserved]] <- NA
  attr(x, "labels") <- labels[!is_reserved]
  x
}

tracker_path <- function(release, path) {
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

  year <- release$year
  archive_url <- release$archive_url
  cache <- tools::R_user_dir("tidynpt", "cache")
  path <- file.path(cache, basename(archive_url))
  if (file.exists(path)) {
    if (tracker_md5(path) == release$archive_md5) {
      return(path)
    }
    cli::cli_inform(c(
      "i" = "The cached {year} archive doesn't match the release checksum.",
      "i" = "Downloading it again."
    ))
  }

  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  staged <- tempfile(tmpdir = cache, fileext = ".zip")
  on.exit(unlink(staged), add = TRUE)
  # R's default 60-second timeout can expire on slow connections.
  old <- options(timeout = max(600, getOption("timeout")))
  on.exit(options(old), add = TRUE)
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
      if (tracker_md5(staged) != release$archive_md5) {
        cli::cli_abort(c(
          "The download doesn't match the published {year} archive.",
          "i" = "NORC may have revised the file, or the transfer was incomplete."
        ))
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
  # file.rename() can't replace an existing file on Windows.
  unlink(path)
  if (!file.rename(staged, path)) {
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

tracker_member <- function(path, member, default) {
  members <- tracker_members(path)
  if (length(members) == 0L) {
    cli::cli_abort(c(
      "No supported data files could be listed in {.file {basename(path)}}.",
      "i" = "Use a valid ZIP containing a CSV, SAV, ZSAV, DTA, or SAS7BDAT file."
    ))
  }
  if (is.null(member)) {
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

tracker_md5 <- function(path) {
  unname(tools::md5sum(path))
}
