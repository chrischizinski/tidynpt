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
  MD5 checksum differs from the release's \`archive_md5\` is downloaded
  again, and a download that doesn't match is rejected.

- table:

  Return one row per source variable (\`"variables"\`) or per response
  code within a source variable (\`"values"\`).

## Value

A tibble.

The variables table has one row per data column, with its name, NORC's
full question text as \`label\`, and its position in the data file.

The values table has one row per response code. \`value\` and
\`value_label\` are NORC's code and label as published, with the code as
text. The package adds three columns: \`value_num\`, the code as a
number (\`NA\` if the code is not numeric); \`value_type\`,
\`"nonresponse"\` for codes \[get_tracker()\] turns into \`NA\` by
default and \`"response"\` otherwise; and \`label_clean\`, the label
without NORC's code prefix, as \[get_tracker()\] returns it. Columns
without value labels, such as day and trip counts, have no rows. So
\`OBSERVE_TRIPS\` has none, although \[get_tracker()\] turns its
unlabeled \`999\` into \`NA\`. In 2025 the workbook omits the
nonresponse code of six columns that the SPSS file labels.
