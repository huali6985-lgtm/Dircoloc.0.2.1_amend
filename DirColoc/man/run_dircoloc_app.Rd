\name{run_dircoloc_app}
\alias{run_dircoloc_app}
\title{Launch the DirColoc Graphical Interface}
\usage{
run_dircoloc_app(language = c("auto", "en", "zh"), ...)
}
\arguments{
\item{language}{Interface language preference. The current interface presents bilingual labels.}
\item{...}{Additional arguments passed to \code{shiny::runApp}.}
}
\description{
Launches the bilingual Shiny graphical interface included with the DirColoc package.
}
\details{
The graphical interface requires the optional packages \pkg{shiny}, \pkg{DT}, and
\pkg{ggplot2}. For a desktop window, use the Electron wrapper included in the
DirColoc 0.2.0 desktop source project.
}
\value{
Called for its side effect of launching the graphical interface.
}
\examples{
\dontrun{
run_dircoloc_app()
}
}
