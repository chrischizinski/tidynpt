format:
    air format .

document:
    Rscript -e 'roxygen2::roxygenise()'

test:
    Rscript -e 'testthat::test_local()'
