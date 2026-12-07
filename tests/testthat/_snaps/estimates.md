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

# lower-case names from get_tracker() give the same estimates

    Code
      estimate_tracker(dplyr::mutate(data, perwgt = 1))
    Condition
      Error in `estimate_tracker()`:
      ! The data has both PERWGT and perwgt.
      i Keep one of them so the estimate uses a known column.

---

    Code
      estimate_tracker(dplyr::select(lower, -perwgt))
    Condition
      Error in `estimate_tracker()`:
      ! The data is missing columns required for "fished".
      x Missing columns: PERWGT.
      i Include these columns when importing with `get_tracker()`.

# readable names from get_tracker() give the same estimates

    Code
      estimate_tracker(dplyr::mutate(readable, PERWGT = 1))
    Condition
      Error in `estimate_tracker()`:
      ! The data has both PERWGT and weight.
      i Keep one of them so the estimate uses a known column.

