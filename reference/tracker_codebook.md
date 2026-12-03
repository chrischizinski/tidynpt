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

A tibble. Response codes are returned as character strings.
