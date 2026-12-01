# DirColoc 0.1.0

**Direction-Aware Bayesian Colocalization Analysis**

DirColoc performs two-trait Bayesian colocalization and decomposes the shared
causal-variant posterior into direction-concordant (H4C) and
direction-discordant (H4D) components.

## Model assumptions and input requirements

- GWAS effect alleles must already be harmonized. This version does not
  harmonize alleles or match variants across input files.
- Trait-specific marginal effect posteriors are treated as independent when
  joint direction probabilities are calculated. Sample overlap or correlated
  estimation errors may violate this assumption.
- The regional model assumes at most one causal variant per trait.
- Equal variant-level shared-causal prior weights are used in this version.
- Perform prior sensitivity analyses and validate with simulations and
  independent datasets before substantive interpretation.

## Installation

```r
install.packages("DirColoc_0.1.0.tar.gz", repos = NULL, type = "source")
library(DirColoc)
```

## Quick start

```r
res <- dircoloc_abf(
  beta1 = c(0.110, 0.104, 0.040),
  se1   = c(0.020, 0.020, 0.020),
  beta2 = c(-0.156, -0.150, -0.051),
  se2   = c(0.030, 0.030, 0.030),
  snp   = c("SNP1", "SNP2", "SNP3")
)
res$summary
res$direction
res$snp_results
```

## Main outputs

- `summary`: H0, H1, H2, H3, H4C, H4D, PP.H4, Q.Concordant and Q.Discordant.
- `direction`: threshold-based descriptive label.
- `snp_results`: variant-level ABFs, conditional H4 weights, direction
  probabilities, and contributions to PP.H4C/PP.H4D.
- `parameters`: prior settings and classification thresholds.
- `assumptions`: key model assumptions.

The implementation enforces, up to floating-point precision:
`sum(SNP.PP.H4) = 1`, `Q.Concordant + Q.Discordant = 1`,
`PP.H4C + PP.H4D = PP.H4`, and
`H0 + H1 + H2 + H3 + H4C + H4D = 1`.
