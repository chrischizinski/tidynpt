# answers that can't be read as yes/no are refused, not counted as no

    Code
      tracker_share(c("Yes", "No", "Yes"), weight)
    Condition
      Error in `tracker_share()`:
      ! `answer` must be numeric response codes or logical.
      x It is a character vector.
      i Use the codes `get_tracker()` returns by default, not `values = "labels"`.

---

    Code
      tracker_share(factor(c("Yes", "No", "Yes")), weight)
    Condition
      Error in `tracker_share()`:
      ! `answer` must be numeric response codes or logical.
      x It is a <factor> object.
      i Use the codes `get_tracker()` returns by default, not `values = "labels"`.

---

    Code
      tracker_share(c(1, 3, 5), weight)
    Condition
      Error in `tracker_share()`:
      ! `answer` must be a yes/no question coded 1 for yes.
      x It contains other codes: 3 and 5.
      i Compare a categorical answer to the codes you want, such as `answer %in% c(1, 2)`.

# weights must be one usable case weight per answer

    Code
      tracker_share(c(1, 0), c(1, NA))
    Condition
      Error in `tracker_share()`:
      ! `weight` must contain one finite, nonnegative case weight per answer.
      i Use the case weights from the original person records.

