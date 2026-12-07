#' Replace NORC's nonresponse codes with `NA`
#'
#' Applies the `reserved = "na"` rule of [get_tracker()] to data that was
#' read with `reserved = "keep"`. A value becomes `NA` when its value label
#' marks it as nonresponse, such as `DON'T KNOW/SKIPPED/REFUSED`, and that
#' value label is removed. `999` in `OBSERVE_TRIPS`, which NORC leaves
#' unlabeled, also becomes `NA`. Other codes, and other columns without value
#' labels, are unchanged.
#'
#' @param data A tibble from [get_tracker()].
#' @param cols <[`tidy-select`][dplyr::dplyr_tidy_select]> Columns to
#'   convert. Defaults to every column.
#' @inheritParams get_tracker
#' @return `data` with the selected columns converted.
#' @export
tracker_reserved_to_na <- function(
  data,
  cols = tidyselect::everything(),
  year = NULL
) {
  release <- tracker_release(year)
  selected <- tidyselect::eval_select(rlang::enquo(cols), data)
  data[selected] <- lapply(data[selected], reserved_to_na)
  data[selected] <- unlabelled_to_na(data[selected], release$year)
  data
}

#' Convert labelled tracker columns to factors
#'
#' Converts each selected column whose values all carry a value label into a
#' factor with one level per label, in code order. Levels drop the code
#' prefix NORC writes into its labels, so `"1 - Yes"` becomes `"Yes"`.
#' Selected labelled columns with unlabelled values, such as `AGE`, become
#' plain numbers instead, because their labels mark only a few special
#' values. Columns without value labels are unchanged.
#'
#' Convert after any recoding that relies on the numeric codes. Run
#' [tracker_reserved_to_na()] first, or read with the default
#' `reserved = "na"`, so nonresponse does not become a level.
#'
#' @inheritParams tracker_reserved_to_na
#' @return `data` with the selected columns converted. Variable labels are
#'   kept.
#' @export
tracker_as_factor <- function(data, cols = tidyselect::everything()) {
  selected <- tidyselect::eval_select(rlang::enquo(cols), data)
  data[selected] <- lapply(data[selected], label_to_factor)
  data
}

label_to_factor <- function(x) {
  if (!haven::is.labelled(x)) {
    return(x)
  }
  x <- strip_code_prefix(x)
  labels <- sort(attr(x, "labels", exact = TRUE))
  # Matching the bare codes avoids slow labelled-vector methods across the
  # file's 470 labelled columns.
  codes <- unclass(x)
  if (!all(is.na(codes) | codes %in% labels)) {
    return(haven::zap_labels(x))
  }
  result <- factor(codes, levels = unname(labels), labels = names(labels))
  attr(result, "label") <- attr(x, "label", exact = TRUE)
  result
}

# NORC writes each code into its label, as in "1 - Yes". The prefix is
# removed only when it repeats the stored code, so a label such as
# "18 - 24 years" for code 2 keeps its text.
code_prefix <- "^\\s*(-?\\d+)\\s+-\\s+"

strip_code_prefix <- function(x) {
  labels <- attr(x, "labels", exact = TRUE)
  if (is.null(labels)) {
    return(x)
  }
  names(labels) <- strip_prefix_text(names(labels), unname(labels))
  attr(x, "labels") <- labels
  x
}

strip_prefix_text <- function(text, codes) {
  prefix <- regmatches(text, regexec(code_prefix, text))
  code <- vapply(
    prefix,
    \(match) if (length(match) == 0L) NA_real_ else as.numeric(match[[2]]),
    numeric(1)
  )
  repeats_code <- !is.na(code) & !is.na(codes) & code == codes
  text[repeats_code] <- sub(code_prefix, "", text[repeats_code])
  text
}

# The SPSS file cuts value labels at 60 characters. NORC's workbook has the
# full text. A label is replaced only when the workbook label for the same
# variable and code continues it, so the file's other labels, including
# codes the workbook omits, are kept.
complete_labels <- function(data, codebook) {
  codebook <- codebook[codebook$name %in% names(data), ]
  for (name in unique(codebook$name)) {
    labels <- attr(data[[name]], "labels", exact = TRUE)
    if (is.null(labels)) {
      next
    }
    rows <- codebook[codebook$name == name, ]
    full <- rows$value_label[match(unname(labels), as.numeric(rows$value))]
    truncated <- !is.na(full) &
      nchar(full) > nchar(names(labels)) &
      startsWith(full, names(labels))
    if (any(truncated)) {
      names(labels)[truncated] <- full[truncated]
      attr(data[[name]], "labels") <- labels
    }
  }
  data
}
