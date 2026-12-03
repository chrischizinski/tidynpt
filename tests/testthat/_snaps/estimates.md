# fishing estimates apply case weights within each age universe

    Code
      estimate_tracker(dplyr::bind_rows(data, data))
    Condition
      Error in `estimate_tracker()`:
      ! PERSONID must be present and unique for each row.
      i Check for missing IDs or joins that produce multiple rows per person.

# the release year sets the response variables and labels results

    Code
      estimate_tracker(data, year = 2019)
    Condition
      Error in `estimate_tracker()`:
      ! `year` must be a single supported participation year.
      i Available years: 2025.

