# Run with Rscript scripts/setup.R
options(repos = c(CRAN = "https://cloud.r-project.org"))
pkgs <- c("shiny", "DT", "ggplot2", "testthat")
missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing)
cat("R dependencies installed.\n")
cat("Next: install Node.js LTS, then run npm install in desktop/.\n")
