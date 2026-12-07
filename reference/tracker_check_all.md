# List check-all question families

A check-all question, such as "Which of these fish did you fish for?",
is stored as one yes/no column per option. A refusal column, named
`*_REF`, marks respondents who refused the whole question. NORC codes
every option of a refused question `0`, the same as an option that was
not chosen. NORC publishes no list of these families. The package builds
one from the release file: each refusal column follows its options, and
the options were asked of the same respondents.

## Usage

``` r
tracker_check_all(year = NULL)
```

## Arguments

- year:

  Participation year. Omit to use the latest known release.

## Value

A tibble with one row per option: `family`, `refused` (the refusal
column), `item` (the option column), and `unsure`, `TRUE` for options
such as `TS_RANGE_DK` that record an "Unsure" answer rather than a
choice. Items include "none" and "other" options.

## Details

NORC's variable label for `INT_REF` describes the identity question, but
its position and responses place it with the `INT_*` interest items.

## See also

[`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
