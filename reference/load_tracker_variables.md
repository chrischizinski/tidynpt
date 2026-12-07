# Browse National Participation Tracker variables

This function is deprecated. Use
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
for variable names and question text, or
[`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
to search them. Both read NORC's codebook instead of the whole data
file.

## Usage

``` r
load_tracker_variables(year = NULL, path = NULL, member = NULL)
```

## Arguments

- year:

  Participation year. Omit to use the latest known release.

- path:

  Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit to use
  the cached archive or download it from NORC. A cached archive whose
  MD5 checksum differs from the release's `archive_md5` is downloaded
  again, and a download that doesn't match is rejected.

- member:

  Exact archive member path. Required when the ZIP contains more than
  one supported data file and no release default matches. Each release
  defaults to the `data_file` listed by
  [`tracker_releases()`](https://chrischizinski.com/tidynpt/reference/tracker_releases.md);
  for 2025, the labeled SPSS file.

## Value

A tibble with one row per source variable and columns for its name,
embedded label, and storage type. Labels absent from the source file are
returned as missing values.
