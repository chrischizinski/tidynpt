# Remove downloaded tracker archives

Deletes archives that
[`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md)
and
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
saved in the package cache. The next call without `path` downloads a
fresh copy.

## Usage

``` r
tracker_clear_cache()
```

## Value

Invisibly, the paths of the removed files.
