# Search tracker variables

Finds variables whose name or question text matches a pattern, using
NORC's codebook. It reads only the codebook, not the data.

## Usage

``` r
tracker_lookup(pattern, year = NULL, path = NULL, include_values = FALSE)
```

## Arguments

- pattern:

  A regular expression, matched without regard to case.

- year:

  Participation year. Omit to use the latest known release.

- path:

  Path to a local ZIP, CSV, SPSS, Stata, or SAS data file. Omit to use
  the cached archive or download it from NORC. A cached archive whose
  MD5 checksum differs from the release's `archive_md5` is downloaded
  again, and a download that doesn't match is rejected.

- include_values:

  Also match response labels, such as `"Southeast"`.

## Value

A tibble of matching rows from the variables table of
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md):
`name`, `label`, `position`, `label_short`, `section`, and `family`.

## Examples

``` r
if (FALSE) { # \dontrun{
tracker_lookup("fish")
tracker_lookup("first time")
tracker_lookup("trout", include_values = TRUE)
} # }
```
