% Generated manually for DirColoc 0.1.0
\name{dircoloc_abf}
\alias{dircoloc_abf}
\title{Direction-aware Bayesian colocalization}
\description{Performs two-trait Bayesian colocalization and decomposes the shared-causal-variant posterior into direction-concordant (H4C) and direction-discordant (H4D) components.}
\usage{
dircoloc_abf(beta1, se1, beta2, se2, snp = seq_along(beta1),
  prior_sd1 = 0.2, prior_sd2 = 0.2, p1 = 1e-04, p2 = 1e-04,
  p12 = 1e-05, direction_threshold = 0.90, sharing_threshold = 0.80)
}
\arguments{
\item{beta1}{Numeric vector of GWAS effect estimates for trait 1.}
\item{se1}{Numeric vector of standard errors for trait 1.}
\item{beta2}{Numeric vector of GWAS effect estimates for trait 2.}
\item{se2}{Numeric vector of standard errors for trait 2.}
\item{snp}{Optional unique variant identifiers.}
\item{prior_sd1}{Positive prior effect standard deviation for trait 1.}
\item{prior_sd2}{Positive prior effect standard deviation for trait 2.}
\item{p1}{Per-variant prior parameter for association with trait 1 only.}
\item{p2}{Per-variant prior parameter for association with trait 2 only.}
\item{p12}{Per-variant prior parameter for a shared causal variant.}
\item{direction_threshold}{Threshold for direction classification.}
\item{sharing_threshold}{Minimum PP.H4 for directionally uncertain classification.}
}
\details{Effect alleles must be harmonized before analysis. Marginal effect posteriors are treated as independent across traits. The regional model assumes at most one causal variant per trait.}
\value{A list of class \code{dircoloc} containing summary probabilities, a direction label, variant-level results, parameters, and assumptions.}
\examples{
x <- dircoloc_abf(c(.110,.104,.040), c(.020,.020,.020),
  c(-.156,-.150,-.051), c(.030,.030,.030),
  snp = c("SNP1","SNP2","SNP3"))
x$summary
}
