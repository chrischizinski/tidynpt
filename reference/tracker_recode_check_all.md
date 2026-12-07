# Set unanswered check-all options to `NA`

NORC codes every option of a check-all question `0` when the respondent
refused it or answered "Unsure", the same as an option not chosen. Those
rows read as "chose none of these" and pull the share choosing each
option toward zero. This function sets the options to `NA` on those
rows, so [`mean()`](https://rdrr.io/r/base/mean.html) and other
summaries leave them out.

## Usage

``` r
tracker_recode_check_all(data, unsure = c("na", "keep"), year = NULL)
```

## Arguments

- data:

  A tibble from
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md),
  with NORC's, lower-case, or readable column names and values as
  labelled codes, plain codes, factors, or NORC's CSV text. Only
  families whose refusal column, or `RACE` for the race options, is
  present are changed.

- unsure:

  How to treat an "Unsure" answer. `"na"`, the default, sets the
  family's options to `NA`, as for a refusal. `"keep"` leaves them as
  coded.

- year:

  Participation year. Omit to use the latest known release.

## Value

`data` with the options of unanswered questions set to `NA`.

## Details

A row counts as unanswered when the family's refusal column (`*_REF`) is
`1` or, with `unsure = "na"`, its "Unsure" column (`*_DK`) is `1`. These
two columns are kept as the record of who refused or was unsure. In
2025, `W_LOC`, `H_LOC`, and `TS_RANGE` have an "Unsure" column.

A row is left unchanged when it is unanswered and also chooses an
option, because the choice is an answer. In 2025 this happens on 13 rows
of the `BOAT` family, and a warning reports such rows.

The race question has no refusal column. NORC's `RACE` column instead
records whether any of `RACE1`-`RACE6` was chosen, and where it is `0`
those six options are set to `NA`. In 2025 that is 37 rows, 28 of them
children aged 6 to 17 and the rest of unknown age; `SCRACE` already
codes them as nonresponse.

Run this before
[`tracker_as_factor()`](https://chrischizinski.com/tidynpt/reference/tracker_as_factor.md)
or summaries of option columns. Families are listed by
[`tracker_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_check_all.md).

## Examples

``` r
if (FALSE) { # \dontrun{
get_tracker(variables = starts_with("INT_")) |>
  tracker_recode_check_all() |>
  dplyr::summarise(dplyr::across(INT_WW:INT_NONE, \(x) mean(x, na.rm = TRUE)))
} # }
```
