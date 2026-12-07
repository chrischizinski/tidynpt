# Replace NORC's nonresponse codes with `NA`

Applies the `reserved = "na"` rule of
[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
to data that was read with `reserved = "keep"`. A value becomes `NA`
when its value label marks it as nonresponse, such as
`DON'T KNOW/SKIPPED/REFUSED`, and that value label is removed. `999` in
`OBSERVE_TRIPS`, which NORC leaves unlabeled, also becomes `NA`. Other
codes, and other columns without value labels, are unchanged.

## Usage

``` r
tracker_reserved_to_na(data, cols = tidyselect::everything(), year = NULL)
```

## Arguments

- data:

  A tibble from
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md).

- cols:

  \<[`tidy-select`](https://dplyr.tidyverse.org/reference/dplyr_tidy_select.html)\>
  Columns to convert. Defaults to every column.

- year:

  Participation year. Omit to use the latest known release.

## Value

`data` with the selected columns converted.
