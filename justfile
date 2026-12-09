format:
    air format .

document:
    Rscript -e 'roxygen2::roxygenise()'

test:
    Rscript -e 'testthat::test_local()'

# Rebuild the precomputed walkthrough article and inst/scripts/walkthrough.R.
walkthrough:
    R CMD INSTALL --no-test-load . >/dev/null
    Rscript data-raw/walkthrough.R

# Rebuild the codebook extract that the variables article reads.
variables:
    R CMD INSTALL --no-test-load . >/dev/null
    Rscript data-raw/variables.R
