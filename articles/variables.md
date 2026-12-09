# Variables in the 2025 tracker data

This table lists every column in the 2025 public-use file, with its
question wording, its section of the survey, and how its answers are
coded. Type in the search box to look across all columns, use the boxes
under each heading to filter one column, and click a row to see its
answer codes.

The table comes from
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md),
which gives you the same information in R:

``` r

library(tidynpt)

tracker_codebook(year = 2025)
tracker_codebook(year = 2025, table = "values")

# Or search names and question text
tracker_lookup("lingcod", year = 2025)
```

**Variable** is NORC’s column name. **Readable name** is the name you
get with `get_tracker(names = "readable")`. **Coding** is
`value_scheme`: `yes_no_01` and `yes_no_12` are yes/no questions coded 1
= yes and 0 or 2 = no, `categorical` columns have labelled answer codes,
and `unlabelled` columns hold numbers or identifiers.
