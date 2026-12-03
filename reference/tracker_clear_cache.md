# Remove downloaded tracker archives

Deletes archives that \[get_tracker()\] and \[tracker_codebook()\] saved
in the package cache. The next call without \`path\` downloads a fresh
copy.

## Usage

``` r
tracker_clear_cache()
```

## Value

Invisibly, the paths of the removed files.
