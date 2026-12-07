# Rebuilds the precomputed walkthrough. NORC's archive isn't available where
# the pkgdown site is built, so the article is knitted here, with real output
# and figures, and committed. Run `just walkthrough` from the package root
# after editing vignettes/articles/walkthrough.Rmd.orig. It needs the 2025
# archive in the package cache or downloadable from NORC.

articles <- "vignettes/articles"
script <- "inst/scripts/walkthrough.R"

# Knit in the articles folder so figures land beside the article.
old <- setwd(articles)
unlink(Sys.glob("walkthrough-*.png"))
knitr::knit("walkthrough.Rmd.orig", "walkthrough.Rmd", quiet = TRUE)
setwd(old)

# The same code as an R script, with the article's headings as RStudio
# sections and its prose as comments.
purled <- knitr::purl(
  file.path(articles, "walkthrough.Rmd.orig"),
  output = tempfile(fileext = ".R"),
  documentation = 2,
  quiet = TRUE
)
lines <- readLines(purled)

# Prose comes out of purl() as roxygen-style "#'" lines and chunks start
# with "## ----label----" markers. Keep the prose, drop the markers, the
# YAML header, the maintainer note (an HTML comment), and the paragraph
# that points readers of the article to this script.
lines <- lines[!grepl("^## ----", lines)]
lines <- lines[!grepl("^#' ---$|^#' title:", lines)]
in_note <- cumsum(grepl("^#' <!--", lines)) -
  cumsum(c(FALSE, utils::head(grepl("^#' -->", lines), -1)))
lines <- lines[in_note == 0]
pointer <- grep("installed with the package as a script", lines)
if (length(pointer) == 1L) {
  ends <- grep("^#' ?$", lines)
  lines <- lines[-seq(max(ends[ends < pointer]), min(ends[ends > pointer]))]
}

# Headings become RStudio sections; other prose becomes plain comments.
heading <- grepl("^#' #+ ", lines)
lines[heading] <- paste(sub("^#' #+ ", "# ", lines[heading]), "----")
lines <- sub("^#' ?", "# ", lines)
# Inline code that the article fills in, such as a count, stays as code.
lines <- gsub("`r ([^`]+)`", "`\\1`", lines)
lines <- sub("^# $", "", lines)
lines <- lines[!(lines == "" & c(lines[-1], "") == "")]
while (lines[[1]] == "") lines <- lines[-1]

header <- c(
  "# A walkthrough of the 2025 National Participation Tracker data",
  "#",
  "# Step through this script in RStudio; its sections match",
  "# https://chrischizinski.com/tidynpt/articles/walkthrough.html",
  "# The first run downloads NORC's release archive, about 21 MB.",
  "#",
  "# Generated from vignettes/articles/walkthrough.Rmd.orig by",
  "# data-raw/walkthrough.R; edit those, not this file.",
  ""
)
writeLines(c(header, lines), script)
