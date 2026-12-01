args <- commandArgs(trailingOnly = TRUE)
port <- if (length(args)) as.integer(args[[1]]) else 8765
root <- Sys.getenv("DIRCOLOC_ROOT", unset = "")
if (!nzchar(root) || !dir.exists(root)) stop("Cannot locate packaged DirColoc application.")
app_dir <- file.path(root, "DirColoc", "inst", "shiny")
if (!dir.exists(app_dir)) app_dir <- file.path(root, "inst", "shiny")
if (!dir.exists(app_dir)) stop("Shiny app directory missing from packaged application.")
required <- c("DirColoc", "shiny", "DT", "ggplot2")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Bundled R library missing packages: ", paste(missing, collapse=", "))
library(DirColoc)\nshiny::runApp(app_dir, host="127.0.0.1", port=port, launch.browser=FALSE)
