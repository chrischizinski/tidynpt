# List National Participation Tracker releases

List National Participation Tracker releases

## Usage

``` r
tracker_releases()
```

## Value

A tibble with one row per participation year, field dates, and links to
NORC's project page, public-use archive, and report. `archive_md5` is
the MD5 checksum of the official archive, used to verify downloads and
the package cache. The remaining columns name the release's default data
file and codebook within the archive, and the source variables that
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
uses for fishing participation and first-time fishing.

## Examples

``` r
tracker_releases()
#> # A tibble: 1 × 11
#>    year field_start field_end  project_url    archive_url report_url archive_md5
#>   <int> <date>      <date>     <chr>          <chr>       <chr>      <chr>      
#> 1  2025 2026-06-16  2026-07-13 https://www.n… https://ww… https://w… 3c06b31277…
#> # ℹ 4 more variables: data_file <chr>, codebook_file <chr>,
#> #   fished_variable <chr>, first_time_variable <chr>
```
