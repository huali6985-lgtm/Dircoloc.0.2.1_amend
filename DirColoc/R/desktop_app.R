#' Launch the DirColoc graphical interface
#'
#' Launches the bilingual Shiny application. When used from the Electron
#' desktop wrapper, Electron supplies the browser window.
#' @param language "auto", "en", or "zh".
#' @param ... Additional arguments passed to shiny::runApp.
#' @export
run_dircoloc_app <- function(language = c("auto", "en", "zh"), ...) {
  if (!requireNamespace("shiny", quietly = TRUE)) {
    stop("Install the optional GUI dependency first: install.packages('shiny')")
  }
  if (!requireNamespace("DT", quietly = TRUE)) {
    stop("Install the optional GUI dependency first: install.packages('DT')")
  }
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    stop("Install the optional GUI dependency first: install.packages('ggplot2')")
  }
  language <- match.arg(language)
  app_dir <- system.file("shiny", package = "DirColoc")
  if (!nzchar(app_dir) || !dir.exists(app_dir)) {
    stop("The installed DirColoc package does not contain inst/shiny.")
  }
  options(DirColoc.language = language)
  shiny::runApp(app_dir, ...)
}
