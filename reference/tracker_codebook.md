# Read NORC's public-use codebook

Read NORC's public-use codebook

## Usage

``` r
tracker_codebook(year = NULL, path = NULL, table = c("variables", "values"))
```

## Arguments

- year:

  Participation year. Omit to use the latest known release.

- path:

  Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit to use
  the cached archive or download it from NORC. A cached archive whose
  MD5 checksum differs from the release's `archive_md5` is downloaded
  again, and a download that doesn't match is rejected.

- table:

  Return one row per source variable (`"variables"`) or per response
  code within a source variable (`"values"`).

## Value

A tibble.

The variables table has one row per data column, with its name, NORC's
full question text as `label`, and its position in the data file. The
package adds seven columns, inferred from the 2025 file rather than
published by NORC:

- `label_short`, the bracketed tag that starts some labels, such as
  `"2024"`, `"REFUSED"`, or a barrier item's text. `NA` for labels
  without one.

- `section`, the questionnaire section: `"sample"` (identifiers, mode,
  weight, and geography), `"demographics"`, `"participation"` (whether
  and when the person did each activity), `"wildlife_watching"`,
  `"fishing"`, `"hunting"`, `"archery_shooting"`, `"identity"`, or
  `"interest"`. Sections are runs of the data file, which follows the
  questionnaire, so columns without a prefix, such as `FWTRIPS`, are
  placed too.

- `family`, the question a column belongs to when one question spans
  several columns: a check-all family from
  [`tracker_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_check_all.md),
  including its refusal column, or a numbered battery such as
  `RACE1`-`RACE6` or `W_BARRIER1`-`W_BARRIER11`. `NA` otherwise.

- `name_readable`, the name `get_tracker(names = "readable")` returns,
  written by hand from the question text. Activity prefixes are `home_`
  (wildlife around the home), `afh_` (wildlife-watching trips away from
  home), `ww_` (wildlife watching), `bird_`, `fish_`, `hunt_`, `boat_`,
  `archery_`, and `target_` (target shooting). Year columns end in the
  year, such as `fish_2022`, and check-all companions end in `_none`,
  `_unsure`, or `_refused`.

- `value_scheme`, how the column codes its answers, read from the value
  labels: `"yes_no_01"` (0 = No, 1 = Yes), `"yes_no_12"` (1 = Yes, 2 =
  No, sometimes 77 = Unsure), `"categorical"` (other labelled answers,
  such as `SEX` or `AGEGROUP`), or `"unlabelled"` (plain values, such as
  weights, day counts, and `AGE`, which labels only its top code `90`).
  Nonresponse codes are not counted.

- `has_nonresponse`, `TRUE` when
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  can turn a code in the column into `NA` by default. This includes the
  unlabelled `999` in `OBSERVE_TRIPS`.

- `label_source`, where the column's value labels come from:
  `"workbook"` (NORC's codebook workbook), `"workbook_and_spss"` (the
  workbook plus a nonresponse code that only NORC's SPSS file labels),
  or `"none"`.

The values table has one row per response code. `value` and
`value_label` are NORC's code and label as published, with the code as
text. In 2025 the workbook omits the nonresponse code `99` of six 0/1
columns, such as `BGHUNT`, that the SPSS file labels. The table adds
those rows, with the SPSS file's label, and `label_source` marks the
columns. The package adds three columns: `value_num`, the code as a
number (`NA` if the code is not numeric); `value_type`; and
`label_clean`, the label without NORC's code prefix, as
[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
returns it. Columns without value labels, such as day and trip counts,
have no rows. So `OBSERVE_TRIPS` has none, although
[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
turns its unlabeled `999` into `NA`.

`value_type` is one of:

- `"nonresponse"`, such as `99 - DON'T KNOW/SKIPPED/REFUSED`. These are
  the only codes
  [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
  turns into `NA` by default.

- `"unsure"`, an answer option labelled "Unsure", such as `77` in
  `F_SONAR`. It is a real answer and is kept.

- `"top_code"`, the only labelled value in a column of plain numbers,
  whose label marks it as open-ended, such as `90` in `AGE` ("90 years
  old or older"). It is kept, but it stands for that value or more.

- `"response"`, any other answer. This includes the top band of a set of
  categories, such as `HINCOME`'s "\$200,000 or more".
