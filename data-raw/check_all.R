# Builds inst/extdata/check_all_2025.csv, the check-all question families
# that tracker_recode_check_all() uses. Run from the package root with the
# NORC archive available:
#   TIDYNPT_ARCHIVE=/path/NORC_TRACKER_PUF_2026.zip Rscript data-raw/check_all.R
#
# NORC publishes no list of check-all families. Each refusal column
# (`*_REF`) follows its items in the file, so a family is the run of 0/1
# columns just before the refusal column that were asked of the same
# respondents. "Same" allows 1% disagreement: in 2025, FISHYEAR_REF and
# HUNTYEAR_REF are NA on 11 and 4 rows whose items were answered, and nine
# rows miss a single INT_* item. The run stops at another refusal column,
# a column with codes other than 0 and 1, or a column asked of other people.
# Review the output by hand: tests/testthat/test-check-all.R checks the
# table against the data.

pkgload::load_all(quiet = TRUE)
archive <- Sys.getenv("TIDYNPT_ARCHIVE")
data <- get_tracker(path = archive, values = "codes", reserved = "keep")
columns <- names(data)

is_binary <- function(x) is.numeric(x) && all(x %in% c(0, 1, NA))
asked_overlap <- function(x, y) {
  sum(!is.na(x) & !is.na(y)) / sum(!is.na(x) | !is.na(y))
}

families <- lapply(grep("_REF$", columns), function(ref) {
  items <- character()
  j <- ref - 1L
  while (
    j >= 1L &&
      !grepl("_REF$", columns[[j]]) &&
      is_binary(data[[j]]) &&
      asked_overlap(data[[j]], data[[ref]]) >= 0.99
  ) {
    items <- c(columns[[j]], items)
    j <- j - 1L
  }
  if (length(items) == 0L) {
    stop("No items found for ", columns[[ref]])
  }
  data.frame(
    family = sub("_REF$", "", columns[[ref]]),
    refused = columns[[ref]],
    item = items,
    # An "Unsure" column marks a respondent who gave no answer, like a refusal.
    unsure = grepl("_DK$", items)
  )
})

utils::write.csv(
  do.call(rbind, families),
  "inst/extdata/check_all_2025.csv",
  row.names = FALSE
)
