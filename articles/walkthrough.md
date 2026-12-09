# A walkthrough of the 2025 tracker data

This walkthrough reads the 2025 National Participation Tracker
public-use file, finds and cleans the variables it needs, reproduces one
of NORC’s published totals, and plots who took part in fishing, hunting,
wildlife watching, and shooting sports, and what keeps past anglers from
fishing.

The same code is installed with the package as a script you can step
through in RStudio:

``` r

file.edit(system.file("scripts", "walkthrough.R", package = "tidynpt"))
```

## Set up

The walkthrough uses dplyr and tidyr for data handling and ggplot2 for
plots.

``` r

library(tidynpt)
library(dplyr)
library(tidyr)
library(ggplot2)
```

All charts share one theme and one colour, a teal from the package’s hex
sticker. Each chart shows a single measure, so one colour is enough.

``` r

teal <- "#00897B"
ink <- "#1E2B26"

theme_tracker <- function() {
  theme_minimal(base_size = 12) +
    theme(
      text = element_text(colour = ink),
      plot.title = element_text(face = "bold", size = 14),
      plot.title.position = "plot",
      plot.subtitle = element_text(colour = "#4A5A54"),
      plot.caption = element_text(colour = "#6B7B75", size = 9),
      plot.caption.position = "plot",
      panel.grid.major.y = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_line(colour = "#E4E9E6", linewidth = 0.3),
      axis.text = element_text(colour = ink)
    )
}

source_note <- paste(
  "Source: NORC National Participation Tracker,",
  "2025 public-use file."
)
```

## Get the data

[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
downloads NORC’s release archive once, checks it, and caches it. With
`names = "readable"`, columns get names written from the question text,
such as `fish_2025` instead of `USFISH`. NORC’s nonresponse codes, such
as `99 - DON'T KNOW/SKIPPED/REFUSED`, become `NA`.

``` r

people <- get_tracker(names = "readable")
people
#> # A tibble: 38,762 × 497
#>   person_id household_id person_number      afwa_region interview_mode
#>   <chr>            <dbl> <dbl+lbl>          <dbl+lbl>   <dbl+lbl>     
#> 1 101551N1        101551 1 [Respondent]     4 [Southea… 2 [Web interv…
#> 2 101551N2        101551 2 [Other HH membe… 4 [Southea… 2 [Web interv…
#> 3 101552N1        101552 1 [Respondent]     1 [West]    2 [Web interv…
#> 4 101553N1        101553 1 [Respondent]     4 [Southea… 2 [Web interv…
#> 5 101555N1        101555 1 [Respondent]     4 [Southea… 2 [Web interv…
#> 6 101558N1        101558 1 [Respondent]     1 [West]    2 [Web interv…
#> # ℹ 38,756 more rows
#> # ℹ 492 more variables: weight <dbl>, msa_status <dbl+lbl>,
#> #   msa_size <dbl+lbl>, urban_rural <dbl+lbl>, age <dbl+lbl>,
#> #   sex <dbl+lbl>, education <dbl+lbl>, hispanic <dbl+lbl>,
#> #   race_specified <dbl+lbl>, race <dbl+lbl>, race_white <dbl+lbl>,
#> #   race_black <dbl+lbl>, race_native_american <dbl+lbl>,
#> #   race_asian <dbl+lbl>, race_pacific_islander <dbl+lbl>, …
```

Each row is one person aged 6 or older. `weight` is NORC’s case weight:
it scales each person up to the number of US residents they represent.

``` r

sum(people$weight)
#> [1] 315466448
```

## Find variables

[`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
searches names and question text without reading the data. Here it finds
the questions about barriers to fishing.

``` r

barriers <- tracker_lookup("prevent you from fishing", year = 2025)
barriers |>
  select(name, name_readable, label_short)
#> # A tibble: 14 × 3
#>   name       name_readable             label_short                    
#>   <chr>      <chr>                     <chr>                          
#> 1 F_BARRIER1 fish_barrier_distance     Distance to preferred places t…
#> 2 F_BARRIER2 fish_barrier_where        Not knowing where to fish      
#> 3 F_BARRIER3 fish_barrier_skills       Lack of skills or knowledge ab…
#> 4 F_BARRIER4 fish_barrier_interest     Lack of interest in fishing    
#> 5 F_BARRIER5 fish_barrier_regulations  Fishing regulations are too co…
#> 6 F_BARRIER6 fish_barrier_license_cost Cost of obtaining a fishing li…
#> # ℹ 8 more rows
```

[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
describes every column. `value_scheme` says how a column codes its
answers. Most yes/no columns use 0 = No and 1 = Yes, but a few use 1 =
Yes and 2 = No, so it is worth checking before comparing against `1`.

``` r

codebook <- tracker_codebook(year = 2025)
codebook |>
  count(value_scheme)
#> # A tibble: 4 × 2
#>   value_scheme     n
#>   <chr>        <int>
#> 1 categorical    123
#> 2 unlabelled      30
#> 3 yes_no_01      340
#> 4 yes_no_12        4

codebook |>
  filter(value_scheme == "yes_no_12") |>
  select(name, name_readable)
#> # A tibble: 4 × 2
#>   name        name_readable  
#>   <chr>       <chr>          
#> 1 F_SONAR     fish_sonar     
#> 2 F_LIVESONAR fish_live_sonar
#> 3 H_TRAINING  hunt_training  
#> 4 TS_TRAINING target_training
```

## Reproduce a published total

[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
reproduces NORC’s published count of people aged 6 and older who fished
in 2025, 50,392,000 (NORC’s report, page 5).

``` r

estimate_tracker(people)
#> # A tibble: 1 × 8
#>    estimate sample_n  n_eff  deff affirmative_n  year measure min_age
#>       <dbl>    <int>  <dbl> <dbl>         <int> <int> <chr>     <int>
#> 1 50392301.    38762 17540.  2.21         12031  2025 fished        6
```

It also accepts groups. Fishing by region:

``` r

people |>
  tracker_as_factor(afwa_region) |>
  group_by(afwa_region) |>
  estimate_tracker()
#> # A tibble: 4 × 9
#>   afwa_region  estimate sample_n n_eff  deff affirmative_n  year
#>   <fct>           <dbl>    <int> <dbl> <dbl>         <int> <int>
#> 1 West         9894863.     8498 3742.  2.27          2200  2025
#> 2 Midwest     12075968.     8786 3587.  2.45          2966  2025
#> 3 Northeast    8140221.     7101 3324.  2.14          1887  2025
#> 4 Southeast   20281249.    14377 6967.  2.06          4978  2025
#> # ℹ 2 more variables: measure <chr>, min_age <int>
```

`n_eff` is the effective sample size after weighting. All four regions
have thousands, so the regional estimates rest on plenty of data.

## How many people took part in each activity

A participation rate here is the weighted share of all US residents aged
6 and older who said yes, which
[`tracker_share()`](https://chrischizinski.com/tidynpt/reference/tracker_share.md)
calculates inside
[`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html).
Like
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md),
it keeps people who didn’t answer in the denominator. The question is
answered by nearly everyone, so the choice barely moves these rates.

``` r

activities <- people |>
  summarise(
    Fishing = tracker_share(fish_2025, weight),
    Hunting = tracker_share(hunt_2025, weight),
    "Wildlife watching" = tracker_share(
      home_2025 %in% 1 | afh_2025 %in% 1,
      weight
    ),
    "Target shooting" = tracker_share(target_2025, weight),
    Archery = tracker_share(archery_2025, weight)
  ) |>
  pivot_longer(everything(), names_to = "activity", values_to = "rate")
activities
#> # A tibble: 5 × 2
#>   activity            rate
#>   <chr>              <dbl>
#> 1 Fishing           0.160 
#> 2 Hunting           0.0543
#> 3 Wildlife watching 0.487 
#> 4 Target shooting   0.139 
#> 5 Archery           0.0658
```

``` r

ggplot(activities, aes(rate, reorder(activity, rate))) +
  geom_col(fill = teal, width = 0.6) +
  geom_text(
    aes(label = scales::percent(rate, accuracy = 1)),
    hjust = -0.2,
    colour = ink,
    size = 3.6
  ) +
  scale_x_continuous(
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.1))
  ) +
  labs(
    title = "Wildlife watching reaches the most people",
    subtitle = "Share of US residents aged 6+ who took part in 2025",
    x = NULL,
    y = NULL,
    caption = paste(
      "Wildlife watching combines interest in wildlife around the home",
      "and trips away from home.",
      source_note,
      sep = "\n"
    )
  ) +
  theme_tracker()
```

![Horizontal bar chart of 2025 participation rates. Wildlife watching is
highest, followed by fishing, target shooting, archery, and
hunting.](walkthrough-plot-activities-1.png)

Horizontal bar chart of 2025 participation rates. Wildlife watching is
highest, followed by fishing, target shooting, archery, and hunting.

## Fishing by age

The file has exact ages, so age bands are built with
[`cut()`](https://rdrr.io/r/base/cut.html). NORC’s file has no exact age
for 129 people, mostly children, and they are left out of this chart.

``` r

by_age <- people |>
  mutate(
    age_band = cut(
      age,
      breaks = c(5, 15, 24, 34, 44, 54, 64, Inf),
      labels = c("6-15", "16-24", "25-34", "35-44", "45-54", "55-64", "65+")
    )
  ) |>
  filter(!is.na(age_band)) |>
  group_by(age_band) |>
  summarise(rate = tracker_share(fish_2025, weight), people = n())
by_age
#> # A tibble: 7 × 3
#>   age_band  rate people
#>   <fct>    <dbl>  <int>
#> 1 6-15     0.228   4836
#> 2 16-24    0.180   4049
#> 3 25-34    0.170   5329
#> 4 35-44    0.168   5028
#> 5 45-54    0.149   4761
#> 6 55-64    0.153   5462
#> # ℹ 1 more row
```

``` r

ggplot(by_age, aes(age_band, rate)) +
  geom_col(fill = teal, width = 0.65) +
  scale_y_continuous(
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.08))
  ) +
  labs(
    title = "Children are the most likely to fish",
    subtitle = "Share of each age band who fished in 2025",
    x = "Age",
    y = NULL,
    caption = source_note
  ) +
  theme_tracker() +
  theme(
    panel.grid.major.y = element_line(colour = "#E4E9E6", linewidth = 0.3),
    panel.grid.major.x = element_blank()
  )
```

![Column chart of the share of each age band that fished in 2025, from
ages 6 to 15 through 65 and older.](walkthrough-plot-age-1.png)

Column chart of the share of each age band that fished in 2025, from
ages 6 to 15 through 65 and older.

## What keeps past anglers from fishing

People aged 16 and older who have ever fished were asked how much each
of 14 barriers prevents them from fishing, from “A great deal” to “Not
at all”. Here a barrier counts as serious when the answer is “A great
deal” or “Quite a bit”, codes 1 and 2. People who didn’t answer an item
are left out of that item’s share.

The barrier names on the chart come from the codebook’s `label_short`,
so they match NORC’s wording.

``` r

barrier_shares <- people |>
  select(weight, starts_with("fish_barrier_")) |>
  pivot_longer(
    -weight,
    names_to = "name_readable",
    values_to = "answer"
  ) |>
  filter(!is.na(answer)) |>
  group_by(name_readable) |>
  summarise(serious = tracker_share(answer %in% 1:2, weight)) |>
  left_join(
    select(codebook, name_readable, label_short),
    by = "name_readable"
  ) |>
  arrange(desc(serious))
barrier_shares
#> # A tibble: 14 × 3
#>   name_readable              serious label_short                      
#>   <chr>                        <dbl> <chr>                            
#> 1 fish_barrier_time            0.322 Lack of time to fish due to othe…
#> 2 fish_barrier_interest        0.255 Lack of interest in fishing      
#> 3 fish_barrier_cost            0.214 Other costs, such as fishing equ…
#> 4 fish_barrier_distance        0.192 Distance to preferred places to …
#> 5 fish_barrier_no_companions   0.190 Lack of people to fish with      
#> 6 fish_barrier_skills          0.172 Lack of skills or knowledge abou…
#> # ℹ 8 more rows
```

``` r

ggplot(barrier_shares, aes(serious, reorder(label_short, serious))) +
  geom_col(fill = teal, width = 0.65) +
  geom_text(
    aes(label = scales::percent(serious, accuracy = 1)),
    hjust = -0.2,
    colour = ink,
    size = 3.3
  ) +
  scale_x_continuous(
    labels = scales::label_percent(),
    expand = expansion(mult = c(0, 0.1))
  ) +
  labs(
    title = "Time is the biggest barrier to fishing",
    subtitle = paste(
      "Share of people 16+ who have ever fished saying each barrier",
      "prevents them\n\"a great deal\" or \"quite a bit\""
    ),
    x = NULL,
    y = NULL,
    caption = source_note
  ) +
  theme_tracker()
```

![Ranked horizontal bar chart of the share of past anglers who say each
of 14 barriers prevents them from fishing a great deal or quite a
bit.](walkthrough-plot-barriers-1.png)

Ranked horizontal bar chart of the share of past anglers who say each of
14 barriers prevents them from fishing a great deal or quite a bit.

## Standard errors

These charts show point estimates. The public file has one case weight
and no replicate weights or design variables, so the uncertainty NORC
reports can’t be reproduced exactly. The [weighted analysis
article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.md)
shows how to compute approximate standard errors with srvyr and what
they can and cannot tell you.
