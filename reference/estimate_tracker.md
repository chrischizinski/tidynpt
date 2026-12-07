# Estimate fishing participation counts

Estimate fishing participation counts

## Usage

``` r
estimate_tracker(
  data,
  measure = c("fished", "first_time"),
  min_age = 6L,
  year = NULL
)
```

## Arguments

- data:

  A tibble of person records from
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md),
  optionally grouped with
  [`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html).
  Keep the `PERSONID`, `AGE`, `PERWGT`, and relevant fishing response
  columns, named as NORC names them, in lower case, or with readable
  names, as from `get_tracker(names = )`. Use SPSS, Stata, or SAS data
  for estimation. NORC's CSV contains response labels as strings.

- measure:

  A fishing measure. Use `"fished"` for participation in the release
  year or `"first_time"` for first-time participation in that year.

- min_age:

  Minimum age, either 6 or 16. All released person records are eligible
  for the 6+ universe, including children with unknown exact age. The
  16+ universe uses known ages.

- year:

  Participation year of `data`. It sets the source variables for
  `measure` and the `year` column of the result. Omit to use the latest
  known release.

## Value

An ungrouped tibble with one row per group and a weighted count of
affirmative responses, plus the number of eligible sampled records and
affirmative responses. The point estimate uses NORC's case weight.

`n_eff` is Kish's effective sample size for the eligible records,
`sum(PERWGT)^2 / sum(PERWGT^2)`. It equals `sample_n` when weights are
equal and falls further below it as weights become more variable. Use it
to flag groups too thin to support a reliable estimate. It is not a
standard error: it reflects weighting alone and ignores NORC's TrueNorth
calibration and the clustering of children within households. The
release supplies no replicate weights or design variables, so
design-based uncertainty cannot be calculated.

`deff` is the design effect from weighting, `sample_n / n_eff`, which
equals `1 + CV^2` of the weights. A value of 2 means the weights cost
half the sample. It shares the limits of `n_eff`. The [weighted analysis
article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.html)
shows how to compute standard errors with srvyr and why to read them
with care.
