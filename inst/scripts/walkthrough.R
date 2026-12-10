# A walkthrough of the 2025 National Participation Tracker data
#
# Step through this script in RStudio; its sections match
# https://chrischizinski.com/tidynpt/articles/walkthrough.html
# The first run downloads NORC's release archive, about 21 MB.
#
# Generated from vignettes/articles/walkthrough.Rmd.orig by
# data-raw/walkthrough.R; edit those, not this file.

# This walkthrough reads the 2025 National Participation Tracker public-use
# file, finds and cleans the variables it needs, reproduces one of NORC's
# published totals, and plots who took part in fishing, hunting, wildlife
# watching, and shooting sports, and what keeps past anglers from fishing.

# Set up ----

# The walkthrough uses dplyr and tidyr for data handling and ggplot2 for
# plots.

library(tidynpt)
library(dplyr)
library(tidyr)
library(ggplot2)

# All charts share a theme and use a teal fill from the package's hex sticker
# with a darker teal outline.

teal <- "#00897B"
teal_border <- "#00534A"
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

# Get the data ----

# `get_tracker()` downloads NORC's release archive once, checks it, and
# caches it. With `names = "readable"`, columns get names written from the
# question text, such as `fish_2025` instead of `USFISH`. NORC's nonresponse
# codes, such as `99 - DON'T KNOW/SKIPPED/REFUSED`, become `NA`.

people <- get_tracker(names = "readable")
people

# Each row is one person aged 6 or older. `weight` is NORC's case weight: it
# scales each person up to the number of US residents they represent.

sum(people$weight)

# Find variables ----

# `tracker_lookup()` searches names and question text without reading the
# data. Here it finds the questions about barriers to fishing.

barriers <- tracker_lookup("prevent you from fishing", year = 2025)
barriers |>
  select(name, name_readable, label_short)

# `tracker_codebook()` describes every column. `value_scheme` says how a
# column codes its answers. Most yes/no columns use 0 = No and 1 = Yes, but
# a few use 1 = Yes and 2 = No, so it is worth checking before comparing
# against `1`.

codebook <- tracker_codebook(year = 2025)
codebook |>
  count(value_scheme)

codebook |>
  filter(value_scheme == "yes_no_12") |>
  select(name, name_readable)

# Reproduce a published total ----

# `estimate_tracker()` reproduces NORC's published count of people aged 6 and
# older who fished in 2025, 50,392,000 (NORC's report, page 5).

estimate_tracker(people)

# It also accepts groups. Fishing by region:

people |>
  tracker_as_factor(afwa_region) |>
  group_by(afwa_region) |>
  estimate_tracker()

# `n_eff` is the effective sample size after weighting. All four regions
# have thousands, so the regional estimates rest on plenty of data.

# How many people took part in each activity ----

# A participation rate here is the weighted share of all US residents aged 6
# and older who said yes, which `tracker_share()` calculates inside
# `summarise()`. Like `estimate_tracker()`, it keeps people who didn't answer
# in the denominator. The question is answered by nearly
# everyone, so the choice barely moves these rates.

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

ggplot(activities, aes(rate, reorder(activity, rate))) +
  geom_col(fill = teal, colour = teal_border, linewidth = 0.45, width = 0.6) +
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

# Fishing by age ----

# The file has exact ages, so age bands are built with `cut()`. NORC's file
# has no exact age for `sum(is.na(people$age))` people, mostly children, and
# they are left out of this chart.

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

ggplot(by_age, aes(age_band, rate)) +
  geom_col(fill = teal, colour = teal_border, linewidth = 0.45, width = 0.65) +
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

# What keeps past anglers from fishing ----

# People aged 16 and older who have ever fished were asked how much each of
# 14 barriers prevents them from fishing, from "A great deal" to "Not at
# all". Here a barrier counts as serious when the answer is "A great deal" or
# "Quite a bit", codes 1 and 2. People who didn't answer an item are left out
# of that item's share.

# The barrier names on the chart come from the codebook's `label_short`, so
# they match NORC's wording.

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

ggplot(barrier_shares, aes(serious, reorder(label_short, serious))) +
  geom_col(fill = teal, colour = teal_border, linewidth = 0.45, width = 0.65) +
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

# Standard errors ----

# These charts show point estimates. The public file has one case weight and
# no replicate weights or design variables, so the uncertainty NORC reports
# can't be reproduced exactly. The
# [weighted analysis article](weighted-analysis.html) shows how to compute
# approximate standard errors with srvyr and what they can and cannot tell
# you.
