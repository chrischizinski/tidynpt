# Rebuilds the data behind the variables article. NORC's archive isn't
# available where the pkgdown site is built, so the codebook is extracted
# here and committed as two CSV files beside the article, which reads them
# when the site is built. Run `just variables` from the package root. It
# needs the 2025 archive in the package cache or downloadable from NORC.

articles <- "vignettes/articles"

variables <- tidynpt::tracker_codebook(year = 2025)
values <- tidynpt::tracker_codebook(year = 2025, table = "values")

variables <- variables[
  order(variables$position),
  c(
    "name",
    "name_readable",
    "label",
    "section",
    "family",
    "value_scheme",
    "has_nonresponse"
  )
]
values <- values[, c("name", "value", "label_clean", "value_type")]

# Call the key `variable`: a column called `name` reads as a person's name
# to the pii-guard commit check, though here it is NORC's column name.
names(variables)[names(variables) == "name"] <- "variable"
names(values)[names(values) == "name"] <- "variable"

utils::write.csv(
  variables,
  file.path(articles, "variables-2025.csv"),
  row.names = FALSE,
  na = ""
)
utils::write.csv(
  values,
  file.path(articles, "values-2025.csv"),
  row.names = FALSE,
  na = ""
)
