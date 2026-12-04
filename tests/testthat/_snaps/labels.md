# the estimator explains how to read data it can use

    Code
      estimate_tracker(data)
    Condition
      Error in `estimate_tracker()`:
      ! AGE or USFISH contains invalid response data.
      i Use numeric age and the original response codes (0, 1, 99, or NA).
      i Import SPSS, Stata, or SAS data with `get_tracker()` and `values = "labelled"` or `"codes"`.

# an unknown values option is rejected

    Code
      get_tracker(path = "unused.zip", values = "text")
    Condition
      Error in `get_tracker()`:
      ! `values` must be one of "labelled", "codes", or "labels", not "text".

