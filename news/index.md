# Changelog

## tidynpt 0.0.0.9000

- New
  [`tracker_share()`](https://chrischizinski.com/tidynpt/reference/tracker_share.md)
  gives the weighted share of people who answered yes, for use in
  [`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html),
  so participation rates for any activity come from one function. Like
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md),
  it keeps people who didn’t answer in the denominator. It refuses
  answer labels and categorical codes, which would otherwise count as
  “no” and give a share of 0.

- New variables article lists every column in the 2025 data in a table
  you can search and filter by section and coding, with each column’s
  answer codes one click away.

- New walkthrough article reads the 2025 data, finds and cleans
  variables, reproduces NORC’s published fishing total, and plots
  participation by activity and age and barriers to fishing. The same
  code is installed as
  `system.file("scripts", "walkthrough.R", package = "tidynpt")`.

- [`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
  also sets `RACE1`-`RACE6` to `NA` where NORC’s `RACE` flag is `0`,
  meaning no race was chosen. In 2025 that is 37 rows, mostly children,
  which `SCRACE` already codes as nonresponse. Before, they counted as
  “not” every race.

- `tracker_codebook(table = "values")` marks two more kinds of code in
  `value_type`: `"unsure"` for “Unsure” answers (`77` in `F_SONAR`,
  `TS_TIMERANGE`, and `TS_CLOSEST`) and `"top_code"` for `AGE`’s `90`,
  which stands for 90 or older. Both are kept by
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md);
  only `"nonresponse"` becomes `NA`. Code that selected
  `value_type == "response"` now leaves these rows out.

- [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  variables gain `value_scheme` (whether yes/no is coded 0/1 or 1/2,
  other categories, or plain values), `has_nonresponse` (whether
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  turns some code in the column into `NA` by default), and
  `label_source`. The values table now includes the nonresponse code
  `99` of six 2025 columns, such as `BGHUNT`, which NORC’s SPSS file
  labels but its codebook workbook leaves out, so it has 1,477 rows
  instead of 1,471.

- `get_tracker(names = "readable")` returns names written by hand from
  NORC’s question text, such as `person_id`, `weight`, `fish_2025`, and
  `hunt_barrier_low_game`, for all 497 columns of the 2025 file.
  [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  lists them in `name_readable`.
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md),
  [`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md),
  and
  [`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
  accept NORC’s, lower-case, or readable names. Columns without a
  readable name keep NORC’s name, with a warning.

- [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  variables gain `label_short` (the bracketed tag that starts some
  labels), `section` (the questionnaire section, from the file’s order),
  and `family` (the check-all question or numbered battery a column
  belongs to). These are inferred by the package, not published by NORC.
  [`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
  returns them too.

- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  and
  [`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
  now turn `999` in `OBSERVE_TRIPS` into `NA` by default. NORC stores it
  without a label, but every other value is at most 365, and keeping it
  more than doubles the weighted mean number of trips (30.2 instead of
  12.8 in 2025). Use `reserved = "keep"` to keep it.
  [`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
  gains `year`.

- New
  [`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
  sets the options of check-all questions to `NA` for respondents who
  refused the question or, by default, answered “Unsure”. NORC codes
  those options `0`, so such respondents otherwise count as choosing
  none of them. Rows that also choose an option are kept and reported.
  New
  [`tracker_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_check_all.md)
  lists the 36 check-all families in 2025, which the package infers from
  the file layout because NORC publishes no list.

- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  gains `names = "lower"` to return lower-case column names, such as
  `usfish`. `variables` is written in the same case.
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  accepts either case. The default, `"source"`, keeps NORC’s names.

- [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  gains `deff`, the design effect from weighting (`sample_n / n_eff`).

- New article on weighted analysis with srvyr: how to reproduce
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md),
  filter the survey design rather than the data, keep nonresponse in
  denominators, and read standard errors from the case weight alone with
  care.

- New
  [`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
  searches variable names and question text, and optionally response
  labels, from the codebook without reading the data.

- `tracker_codebook(table = "values")` gains `value_num`, `value_type`
  (`"nonresponse"` for codes
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  turns into `NA`), and `label_clean` (the label as
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  returns it). Existing columns are unchanged.

- [`load_tracker_variables()`](https://chrischizinski.com/tidynpt/reference/load_tracker_variables.md)
  is deprecated. It read the whole data file to list names and labels;
  use
  [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  or
  [`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md).

- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  gains `values` to return labelled columns as labelled codes
  (`"labelled"`, the default), plain numbers (`"codes"`), or factors
  (`"labels"`). Value labels drop the code prefix NORC writes into them,
  so `"1 - Yes"` becomes `"Yes"`. Labels the SPSS file cuts at 60
  characters are completed from the release ZIP’s codebook workbook.

- New
  [`tracker_reserved_to_na()`](https://chrischizinski.com/tidynpt/reference/tracker_reserved_to_na.md)
  and
  [`tracker_as_factor()`](https://chrischizinski.com/tidynpt/reference/tracker_as_factor.md)
  apply the nonresponse and factor conversions to selected columns after
  import.

- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  gains `reserved`. By default (`"na"`), values that NORC labels as
  nonresponse, such as `99 - DON'T KNOW/SKIPPED/REFUSED`, become `NA`,
  and their value labels are removed. NORC’s 2025 file stores these
  codes as ordinary values, so a plain
  [`mean()`](https://rdrr.io/r/base/mean.html) counted them as answers.
  SPSS user-defined missing codes also become `NA`. `77 - Unsure`, the
  `AGE` top code `90`, and columns without value labels are unchanged.
  Use `reserved = "keep"` for the source codes.
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  results are the same either way (breaking change).

- Downloads and the package cache are checked against the release’s MD5
  checksum (`archive_md5` in
  [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md)).
  A mismatched cached archive is downloaded again; a mismatched download
  is rejected and not cached. Downloads allow at least 10 minutes.

- [`tracker_clear_cache()`](https://chrischizinski.com/tidynpt/reference/tracker_clear_cache.md)
  removes downloaded archives.

- [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md)
  lists each release’s default data file, codebook, and fishing source
  variables.
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md),
  [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md),
  and
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  read these instead of fixed 2025 names.

- [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  gains `year` to name the release of the data. It sets the source
  variables and the result’s `year` column, and unknown years are
  rejected.

- Import and estimation errors give more context and suggest how to
  recover. Failed downloads explain how to open a local ZIP with `path`.

- [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  calculates case-weighted fishing counts for 2025. `n_eff` reports
  Kish’s effective sample size for each group, a weighting-only guide to
  thin groups. It is not a standard error.

- [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  imports local files and caches release downloads. The 2025 archive
  defaults to the labeled SPSS file.

- [`load_tracker_variables()`](https://chrischizinski.com/tidynpt/reference/load_tracker_variables.md)
  lists source names, labels, and storage types.

- [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  reads NORC’s Excel variable and response-code tables.

- [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md)
  lists the 2025 release and its source links.
