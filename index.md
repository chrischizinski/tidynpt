# tidynpt

tidynpt is an independently developed R package for working with
public-use data from NORC’s National Participation Tracker. NORC
publishes the survey data and reports. The package reads the files into
tibbles for tidyverse workflows.

Documentation: <https://chrischizinski.com/tidynpt/>

For a worked example, from reading the data to plotting participation
and barriers to fishing, see the
[walkthrough](https://chrischizinski.com/tidynpt/articles/walkthrough.html).
The same code is installed as a script:
`file.edit(system.file("scripts", "walkthrough.R", package = "tidynpt"))`.

Install the development version from GitHub with
[pak](https://pak.r-lib.org/):

``` r

# install.packages("pak")
pak::pak("chrischizinski/tidynpt")
```

``` r

library(tidynpt)

tracker_releases()
```

Use a local copy of the 2025 release to browse variables and response
codes.

``` r

path <- "NORC_TRACKER_PUF_2026.zip"

tracker_lookup("fish", path = path)

tracker_codebook(path = path, table = "values") |>
  dplyr::filter(name == "USFISH")
```

Import selected columns from the labeled SPSS file and estimate fishing
participation counts nationally and by AFWA region.

``` r

people <- get_tracker(
  path = path,
  variables = c(PERSONID, AGE, PERWGT, AFWA_REGION, USFISH, FISHFIRST25)
)

estimate_tracker(people)
estimate_tracker(people, measure = "first_time")

people |>
  dplyr::group_by(AFWA_REGION) |>
  estimate_tracker(min_age = 16)
```

The archive has one row per released person. `PERSONID` identifies a
person and `ID` identifies their household. `LINENUM` distinguishes
adult respondents from the children they report on. The import keeps
NORC’s column names and numeric response codes. Values NORC labels as
nonresponse, such as `99 - DON'T KNOW/SKIPPED/REFUSED`, become `NA`, so
summaries such as [`mean()`](https://rdrr.io/r/base/mean.html) leave
them out; set `reserved = "keep"` to keep them. Value labels drop NORC’s
code prefix (`"1 - Yes"` becomes `"Yes"`).

Choose how labelled columns are returned with `values`: `"labelled"`
(the default) keeps codes with labels attached, `"codes"` returns plain
numbers, and `"labels"` returns factors.
[`tracker_as_factor()`](https://chrischizinski.com/tidynpt/reference/tracker_as_factor.md)
converts selected columns after import, for example to group by region
while keeping responses numeric. Set `names = "lower"` for lower-case
column names, such as `usfish`, or `names = "readable"` for names
written from the question text, such as `fish_2025` and
`fish_barrier_low_fish`.
[`estimate_tracker()`](https://chrischizinski.com/tidynpt/reference/estimate_tracker.md)
accepts any of them, and
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
lists the readable names.

Check-all questions, such as which fish species someone fished for,
store one yes/no column per option. NORC codes every option `0` when a
respondent refused the question or answered “Unsure”, so those answers
count as “chose none”.
[`tracker_recode_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_recode_check_all.md)
sets those options to `NA`, and
[`tracker_check_all()`](https://chrischizinski.com/tidynpt/reference/tracker_check_all.md)
lists the question families.

``` r

people |>
  tracker_as_factor(AFWA_REGION) |>
  dplyr::count(AFWA_REGION, wt = PERWGT)

get_tracker(path = path, variables = c(PERWGT, USFISH), values = "labels") |>
  dplyr::filter(USFISH == "Yes")
```

Omit `path` to use the package cache or download from NORC. Set `member`
to read another data file in the archive. NORC’s CSV contains text
response labels. Use one of the statistical file formats for estimation.
Use
[`tracker_lookup()`](https://chrischizinski.com/tidynpt/reference/tracker_lookup.md)
to search variable names and question text, and
[`tracker_codebook()`](https://chrischizinski.com/tidynpt/reference/tracker_codebook.md)
for the published variable and response-code tables.

The 2025 archive releases AFWA regions. The estimator returns
case-weighted fishing counts. Its national estimates reproduce NORC’s
published totals for participants ages 6 and older, participants ages 16
and older, and first-time participants ages 6 and older after rounding
to the nearest thousand.

The public file has no replicate weights or design variables, so the
package does not report standard errors. Each estimate instead carries
`n_eff`, Kish’s effective sample size from the case weights. Treat a
small `n_eff` as a sign that a group is too thin to estimate reliably.
`deff`, which is `sample_n / n_eff`, gives the same information as a
design effect. NORC’s report publishes margins of sampling error for the
national totals. The [weighted analysis
article](https://chrischizinski.com/tidynpt/articles/weighted-analysis.html)
shows how to get standard errors with srvyr and what they leave out.

To check those benchmarks against your own copy of the archive, set
`TIDYNPT_ARCHIVE` to the ZIP’s path before running the tests. Without
it, the benchmark tests are skipped.

[Source data and
documentation](https://www.norc.org/research/projects/national-participation-tracker-fishing-hunting-wildlife-watching.html)
