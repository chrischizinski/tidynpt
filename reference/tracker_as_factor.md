# Convert labelled tracker columns to factors

Converts each selected column whose values all carry a value label into
a factor with one level per label, in code order. Levels drop the code
prefix NORC writes into its labels, so `"1 - Yes"` becomes `"Yes"`.
Selected labelled columns with unlabelled values, such as `AGE`, become
plain numbers instead, because their labels mark only a few special
values. Columns without value labels are unchanged.

## Usage

``` r
tracker_as_factor(data, cols = tidyselect::everything())
```

## Arguments

- data:

  A tibble from
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md).

- cols:

  \<[`tidy-select`](https://dplyr.tidyverse.org/reference/dplyr_tidy_select.html)\>
  Columns to convert. Defaults to every column.

## Value

`data` with the selected columns converted. Variable labels are kept.

## Details

Convert after any recoding that relies on the numeric codes. Run
[`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
first, or read with the default `reserved = "na"`, so nonresponse does
not become a level.
