# Read National Participation Tracker microdata

Read National Participation Tracker microdata

## Usage

``` r
get_tracker(year = NULL, path = NULL, variables = NULL, member = NULL)
```

## Arguments

- year:

  Participation year. Omit to use the latest known release.

- path:

  Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit to use
  the cached archive or download it from NORC. A cached archive whose
  MD5 checksum differs from the release's \`archive_md5\` is downloaded
  again, and a download that doesn't match is rejected.

- variables:

  Optional tidyselect expression for source columns.

- member:

  Exact archive member path. Required when the ZIP contains more than
  one supported data file and no release default matches. Each release
  defaults to the \`data_file\` listed by \[tracker_releases()\]; for
  2025, the labeled SPSS file.

## Value

A tibble with the source file's rows and column names. SPSS variable
labels, value labels, and user-defined missing codes are retained when
present. CSV column types are inferred across all rows.
