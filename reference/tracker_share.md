# Weighted share of people who answered yes

Use inside
[`dplyr::summarise()`](https://dplyr.tidyverse.org/reference/summarise.html)
to estimate a participation rate, such as the share of people who
fished, for the whole data or for each group.

## Usage

``` r
tracker_share(answer, weight)
```

## Arguments

- answer:

  A yes/no column: codes where `1` means yes, as
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  returns them by default, or a logical vector such as
  `fish_2025 %in% 1 | hunt_2025 %in% 1`. Codes `0` and `2` mean no,
  covering both of NORC's yes/no codings, and `99` and `NA` mean no
  answer. Answer labels, such as from `get_tracker(values = "labels")`,
  are refused, because none of them would count as yes.

- weight:

  Case weights, usually `PERWGT` (`weight` with readable names).

## Value

A single number between 0 and 1.

## Details

The denominator is everyone in `answer`, including people who didn't
answer. NORC's published totals count them among the population but not
among participants, and
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
does the same. To get the share among people who answered, filter out
the `NA`s first.

The result is a point estimate. The release has no replicate weights or
design variables, so it has no standard error; the [weighted analysis
article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.html)
shows how to get an approximate one with srvyr.

## See also

[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
for weighted counts of anglers.

## Examples

``` r
people <- tibble::tibble(
  fish_2025 = c(1, 0, 1, NA),
  hunt_2025 = c(0, 0, 1, 0),
  weight = c(100, 300, 50, 50)
)

people |>
  dplyr::summarise(
    fished = tracker_share(fish_2025, weight),
    fished_or_hunted = tracker_share(fish_2025 %in% 1 | hunt_2025 %in% 1, weight)
  )
#> # A tibble: 1 × 2
#>   fished fished_or_hunted
#>    <dbl>            <dbl>
#> 1    0.3              0.3
```
