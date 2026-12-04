# Replace NORC's nonresponse codes with \`NA\`

Applies the \`reserved = "na"\` rule of \[get_tracker()\] to data that
was read with \`reserved = "keep"\`. A value becomes \`NA\` when its
value label marks it as nonresponse, such as \`DON'T
KNOW/SKIPPED/REFUSED\`, and that value label is removed. Other codes,
and columns without value labels, are unchanged.

## Usage

``` r
tracker_reserved_to_na(data, cols = tidyselect::everything())
```

## Arguments

- data:

  A tibble from \[get_tracker()\].

- cols:

  \<\[\`tidy-select\`\]\[dplyr::dplyr_tidy_select\]\> Columns to
  convert. Defaults to every column.

## Value

\`data\` with the selected columns converted.
