# tidynpt 0.0.0.9000

* Import and estimation errors give more context and suggest how to recover.
  Failed downloads explain how to open a local ZIP with `path`.

* `estimate_tracker()` calculates case-weighted fishing counts for 2025.
  `n_eff` reports Kish's effective sample size for each group, a
  weighting-only guide to thin groups. It is not a standard error.
* `get_tracker()` imports local files and caches release downloads. The 2025
  archive defaults to the labeled SPSS file.
* `load_tracker_variables()` lists source names, labels, and storage types.
* `tracker_codebook()` reads NORC's Excel variable and response-code tables.
* `tracker_releases()` lists the 2025 release and its source links.
