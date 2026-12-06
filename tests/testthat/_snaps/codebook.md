# a ZIP without the codebook says how to recover

    Code
      tracker_codebook(path = archive)
    Condition
      Error in `tracker_codebook()`:
      ! Couldn't identify a single NORC codebook in 'public-use.zip'.
      i Use the official NORC ZIP or supply the codebook workbook directly with `path`.

# lookup searches names and question text without reading the data

    Code
      tracker_lookup(c("a", "b"), path = path)
    Condition
      Error in `tracker_lookup()`:
      ! `pattern` must be a single nonempty string.

