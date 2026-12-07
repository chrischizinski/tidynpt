# Read National Participation Tracker microdata

Read National Participation Tracker microdata

## Usage

``` r
get_tracker(
  year = NULL,
  path = NULL,
  variables = NULL,
  member = NULL,
  reserved = c("na", "keep"),
  values = c("labelled", "codes", "labels"),
  names = c("source", "lower", "readable")
)
```

## Arguments

- year:

  Participation year. Omit to use the latest known release.

- path:

  Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit to use
  the cached archive or download it from NORC. A cached archive whose
  MD5 checksum differs from the release's `archive_md5` is downloaded
  again, and a download that doesn't match is rejected.

- variables:

  Optional tidyselect expression for source columns.

- member:

  Exact archive member path. Required when the ZIP contains more than
  one supported data file and no release default matches. Each release
  defaults to the `data_file` listed by
  [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md);
  for 2025, the labeled SPSS file.

- reserved:

  How to return NORC's nonresponse codes. `"na"`, the default, replaces
  them with `NA` so that summaries such as
  [`mean()`](https://rdrr.io/r/base/mean.html) and
  [`sum()`](https://rdrr.io/r/base/sum.html) leave them out. `"keep"`
  returns the source codes unchanged.

- values:

  How to return labelled response columns. `"labelled"`, the default,
  keeps the numeric codes with their value labels attached. `"codes"`
  returns plain numbers, with labels available from
  [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md).
  `"labels"` returns factors, as
  [`tracker_as_factor()`](https://chrischizinski.com/tidynpt/reference/tracker_as_factor.md)
  describes.

- names:

  How to return column names. `"source"`, the default, keeps NORC's
  names, such as `PERSONID` and `USFISH`. `"lower"` returns them in
  lower case, such as `personid` and `usfish`. `"readable"` returns
  names written from NORC's question text, such as `person_id`,
  `fish_2025`, and `fish_barrier_low_fish`. The `name_readable` column
  of
  [`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
  lists them. Write `variables` with the names you request.
  [`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
  and
  [`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
  accept any of the three.

## Value

A tibble with the source file's rows and column names, named as set by
`names`. Variable labels are retained when present. CSV column types are
inferred across all rows, and CSV columns hold NORC's label text as
stored.

Value labels drop the code prefix NORC writes into them, so `"1 - Yes"`
becomes `"Yes"`. NORC's SPSS file cuts value labels at 60 characters.
When the data come from the release ZIP, those labels are completed from
the ZIP's codebook workbook.

With `reserved = "na"`, a value becomes `NA` when its value label marks
it as nonresponse, such as `99 - DON'T KNOW/SKIPPED/REFUSED` in most
2025 response columns and `999` in `AGE` and `TS_DISTANCE`. That value
label is removed. In NORC's CSV, cells holding such a label become `NA`.
SPSS user-defined missing codes also become `NA`. Other codes are kept,
including `77 - Unsure`, the `AGE` top code `90`, and values in columns
without value labels. The exception is `999` in `OBSERVE_TRIPS`, which
NORC leaves unlabeled and does not document. It becomes `NA` in every
file format, because no other value exceeds 365 trips a year. NORC's SAS
data file has no value labels, so its other nonresponse codes are kept.

With `reserved = "keep"`, codes are returned as stored, and SPSS
user-defined missing codes are retained with their `na_values`.
