# a refusal that also chooses an option keeps the answer and warns

    Code
      recoded <- tracker_recode_refusals(boating())
    Condition
      Warning:
      Some rows mark a refusal and also choose an option.
      i These rows were left unchanged: BOAT_REF (1 row).

# options without their refusal column are kept and reported

    Code
      kept <- tracker_recode_refusals(data[c("MOTORBOAT")])
    Condition
      Warning:
      Options of some check-all questions were kept as coded.
      x Missing refusal columns: BOAT_REF.
      i Include these columns when importing with `get_tracker()`.

# check-all families are listed per release

    Code
      tracker_check_all(year = 2019)
    Condition
      Error in `tracker_check_all()`:
      ! `year` must be a single supported participation year.
      i Available years: 2025.

