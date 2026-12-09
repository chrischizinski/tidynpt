# Weighted analysis with srvyr

[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
returns weighted counts of anglers. For proportions, other variables, or
standard errors, the [srvyr](https://cran.r-project.org/package=srvyr)
package works on the same data. This article shows how to set it up so
its totals agree with
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md),
and what its standard errors can and cannot tell you.

## Set up the design

The public file carries one case weight, `PERWGT`, and no strata,
clusters, or replicate weights. The design is therefore declared with
the weight alone.

``` r

library(tidynpt)
library(srvyr)

tracker <- get_tracker(
  variables = c("PERSONID", "AGE", "PERWGT", "USFISH", "AFWA_REGION")
)
design <- as_survey_design(tracker, weights = PERWGT)
```

The weighted count of people who fished matches
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md):

``` r

design |>
  summarise(anglers = survey_total(USFISH %in% 1))
#> # A tibble: 1 × 2
#>    anglers anglers_se
#>      <dbl>      <dbl>
#> 1 50392301.    647936.
```

## Filter the design, not the data

To estimate for a subgroup, such as people 16 and older, filter the
design. Filtering the data first and then building the design gives the
same estimate but a smaller standard error, because it treats the size
of the subgroup as known when it was itself estimated from the sample.

``` r

# Right: the design still knows about everyone who was sampled.
design |>
  filter(AGE >= 16, AGE <= 90) |>
  summarise(anglers = survey_total(USFISH %in% 1))
#> anglers 41174809, standard error 588426

# Wrong: the standard error is too small.
tracker |>
  dplyr::filter(AGE >= 16, AGE <= 90) |>
  as_survey_design(weights = PERWGT) |>
  summarise(anglers = survey_total(USFISH %in% 1))
#> anglers 41174809, standard error 582941
```

The gap is about 1% for this large group and grows as the group gets
smaller.
[`group_by()`](https://dplyr.tidyverse.org/reference/group_by.html) on
the design is safe for the same reason.

## Keep nonresponse in the denominator

[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
returns NORC’s “don’t know, skipped, or refused” code as `NA`. The
published totals count those people among the population but not among
anglers, which is what `USFISH %in% 1` does. Dropping them with
`na.rm = TRUE` answers a different question: the share among people who
answered.

``` r

design |>
  summarise(
    # Share of everyone, nonresponse counted as not fishing.
    fished = survey_mean(USFISH %in% 1),
    # Share of those who answered.
    fished_answered = survey_mean(USFISH, na.rm = TRUE)
  )
```

The two agree closely for `USFISH`, where nonresponse is rare. Check
before relying on that for other questions.

## Groups

Labelled columns from
[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
work as groups directly. Convert them to factors if you want region
names rather than codes in the output.

``` r

design |>
  mutate(AFWA_REGION = haven::as_factor(AFWA_REGION)) |>
  group_by(AFWA_REGION) |>
  summarise(anglers = survey_total(USFISH %in% 1))
```

## Read the standard errors with care

A design declared from the weight alone treats every person as an
independent draw. The tracker is not sampled that way:

- Children are reported by an adult in the same household, so household
  members’ answers are related. That makes the true uncertainty larger.
- NORC’s TrueNorth method calibrates the sample with a model, and the
  uncertainty in that model is not part of the weight.

Calibration can narrow uncertainty as well as widen it, so the net
effect cannot be computed from the public file. Treat these standard
errors as likely too small, not as a margin of error. NORC publishes
margins of sampling error for its national totals; use those where they
exist. For groups,
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
reports `n_eff` and `deff`, which show how much the weights shrink the
sample:

``` r

tracker |>
  dplyr::group_by(AFWA_REGION) |>
  estimate_tracker()
```

In the 2025 release the weights roughly halve the effective sample
nationally (38,762 records, `n_eff` about 17,540, `deff` about 2.2). A
group whose `n_eff` is small is too thin to support an estimate,
whatever its standard error says.
