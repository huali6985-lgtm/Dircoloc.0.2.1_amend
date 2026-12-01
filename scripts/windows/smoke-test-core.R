# Run from project root in R
stopifnot(file.exists("DirColoc/R/dircoloc_abf.R"))
source("DirColoc/R/dircoloc_abf.R", local = .GlobalEnv)
x <- dircoloc_abf(
  beta1=c(.110,.104,.040), se1=c(.020,.020,.020),
  beta2=c(-.156,-.150,-.051), se2=c(.030,.030,.030),
  snp=c("SNP1","SNP2","SNP3")
)
stopifnot(inherits(x,"dircoloc"))
stopifnot(abs(sum(x$summary[c("H0","H1","H2","H3","H4C","H4D")])-1) < 1e-10)
stopifnot(abs(x$summary["H4C"] + x$summary["H4D"] - x$summary["PP.H4"]) < 1e-10)
stopifnot(abs(sum(x$snp_results$SNP.PP.H4)-1) < 1e-10)
cat("DirColoc core smoke test passed.\\n")
