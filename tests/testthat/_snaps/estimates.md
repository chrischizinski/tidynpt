# fishing estimates apply case weights within each age universe

    Code
      estimate_tracker(dplyr::bind_rows(data, data))
    Condition
      Error in `estimate_tracker()`:
      ! PERSONID must be present and unique for each row.
      i Check for missing IDs or joins that produce multiple rows per person.

