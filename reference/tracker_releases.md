# List National Participation Tracker releases

List National Participation Tracker releases

## Usage

``` r
tracker_releases()
```

## Value

A tibble with one row per participation year, field dates, and links to
NORC's project page, public-use archive, and report. The remaining
columns name the release's default data file and codebook within the
archive, and the source variables that \[estimate_tracker()\] uses for
fishing participation and first-time fishing.

## Examples

``` r
tracker_releases()
#> # A tibble: 1 × 10
#>    year field_start field_end  project_url      archive_url report_url data_file
#>   <int> <date>      <date>     <chr>            <chr>       <chr>      <chr>    
#> 1  2025 2026-06-16  2026-07-13 https://www.nor… https://ww… https://w… NORC_TRA…
#> # ℹ 3 more variables: codebook_file <chr>, fished_variable <chr>,
#> #   first_time_variable <chr>
```
