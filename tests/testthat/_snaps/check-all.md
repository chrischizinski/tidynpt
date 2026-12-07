# a refusal that also chooses an option keeps the answer and warns

    Code
      recoded <- tracker_recode_check_all(boating())
    Condition
      Warning:
      Some rows refuse or answer "Unsure" and also choose an option.
      i These rows were left unchanged: BOAT (1 row).

# an 'Unsure' answer that also chooses an option keeps the answer

    Code
      recoded <- tracker_recode_check_all(locations())
    Condition
      Warning:
      Some rows refuse or answer "Unsure" and also choose an option.
      i These rows were left unchanged: W_LOC (1 row).

# a missing 'Unsure' column is reported, and refusals still recode

    Code
      recoded <- tracker_recode_check_all(data)
    Condition
      Warning:
      Some unanswered check-all options were kept as coded.
      x Missing columns: W_LOC_DK.
      i Include these columns when importing with `get_tracker()`.

# options without their refusal column are kept and reported

    Code
      kept <- tracker_recode_check_all(data[c("MOTORBOAT")])
    Condition
      Warning:
      Some unanswered check-all options were kept as coded.
      x Missing columns: BOAT_REF.
      i Include these columns when importing with `get_tracker()`.

# check-all families are listed per release

    Code
      tracker_check_all(year = 2019)
    Condition
      Error in `tracker_check_all()`:
      ! `year` must be a single supported participation year.
      i Available years: 2025.

# race options become NA where NORC flags no race chosen

    Code
      kept <- tracker_recode_check_all(data[-1])
    Condition
      Warning:
      Some unanswered check-all options were kept as coded.
      x Missing columns: RACE.
      i Include these columns when importing with `get_tracker()`.

