# Changelog

## tidynpt 0.0.0.9000

- Downloads and the package cache are checked against the release’s MD5
  checksum (`archive_md5` in
  [`tracker_releases()`](https://chrischizinski.github.io/tidynpt/reference/tracker_releases.md)).
  A mismatched cached archive is downloaded again; a mismatched download
  is rejected and not cached. Downloads allow at least 10 minutes.

- [`tracker_clear_cache()`](https://chrischizinski.github.io/tidynpt/reference/tracker_clear_cache.md)
  removes downloaded archives.

- [`tracker_releases()`](https://chrischizinski.github.io/tidynpt/reference/tracker_releases.md)
  lists each release’s default data file, codebook, and fishing source
  variables.
  [`get_tracker()`](https://chrischizinski.github.io/tidynpt/reference/get_tracker.md),
  [`tracker_codebook()`](https://chrischizinski.github.io/tidynpt/reference/tracker_codebook.md),
  and
  [`estimate_tracker()`](https://chrischizinski.github.io/tidynpt/reference/estimate_tracker.md)
  read these instead of fixed 2025 names.

- [`estimate_tracker()`](https://chrischizinski.github.io/tidynpt/reference/estimate_tracker.md)
  gains `year` to name the release of the data. It sets the source
  variables and the result’s `year` column, and unknown years are
  rejected.

- Import and estimation errors give more context and suggest how to
  recover. Failed downloads explain how to open a local ZIP with `path`.

- [`estimate_tracker()`](https://chrischizinski.github.io/tidynpt/reference/estimate_tracker.md)
  calculates case-weighted fishing counts for 2025. `n_eff` reports
  Kish’s effective sample size for each group, a weighting-only guide to
  thin groups. It is not a standard error.

- [`get_tracker()`](https://chrischizinski.github.io/tidynpt/reference/get_tracker.md)
  imports local files and caches release downloads. The 2025 archive
  defaults to the labeled SPSS file.

- [`load_tracker_variables()`](https://chrischizinski.github.io/tidynpt/reference/load_tracker_variables.md)
  lists source names, labels, and storage types.

- [`tracker_codebook()`](https://chrischizinski.github.io/tidynpt/reference/tracker_codebook.md)
  reads NORC’s Excel variable and response-code tables.

- [`tracker_releases()`](https://chrischizinski.github.io/tidynpt/reference/tracker_releases.md)
  lists the 2025 release and its source links.
