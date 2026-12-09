# Package index

## Get the data

List NORC’s releases, read the public-use file into a tibble, and manage
the downloaded archive.

- [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md)
  : List National Participation Tracker releases
- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  : Read National Participation Tracker microdata
- [`tracker_clear_cache()`](https://chrischizinski.com/tidynpt/reference/tracker_clear_cache.md)
  : Remove downloaded tracker archives

## Explore the codebook

Find variables by name or question text, and see how each column codes
its answers, without reading the data.

- [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  : Read NORC's public-use codebook
- [`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
  : Search tracker variables
- [`tracker_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_check_all.md)
  : List check-all question families
- [`load_tracker_variables()`](https://chrischizinski.com/tidynpt/reference/load_tracker_variables.md)
  : Browse National Participation Tracker variables

## Clean responses

Turn nonresponse codes into `NA`, labels into factors, and unanswered
check-all questions into missing values.

- [`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
  :

  Replace NORC's nonresponse codes with `NA`

- [`tracker_as_factor()`](https://chrischizinski.com/tidynpt/reference/tracker_as_factor.md)
  : Convert labelled tracker columns to factors

- [`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
  :

  Set unanswered check-all options to `NA`

## Estimate participation

- [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  : Estimate fishing participation counts
- [`tracker_share()`](https://chrischizinski.com/tidynpt/reference/tracker_share.md)
  : Weighted share of people who answered yes
