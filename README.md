# DirColoc 0.2.0 — Bilingual desktop application

## What is included
- Original DirColoc 0.1.1 core algorithm copied from the supplied source archive.
- Bilingual (English/Chinese) Shiny interface.
- Electron desktop shell for Windows and Linux.
- CSV/TSV import, column mapping, conservative allele harmonisation, priors/thresholds.
- DirColoc analysis, conventional five-hypothesis comparison view (H4C + H4D collapsed), posterior plots, SNP table, QC display and CSV/TXT/PDF exports.
- Source package and basic core-algorithm tests.

## Important scientific limitations
1. Effect alleles must be harmonised. If EA/OA columns are supplied for both traits, this app retains exact allele matches, flips beta2 for swapped alleles, and excludes strand-ambiguous A/T and C/G SNPs. It does not infer strand from allele frequency.
2. If EA/OA are not supplied, the user must explicitly confirm that the beta directions are already harmonised. The app cannot independently verify this.
3. The core method assumes independent marginal effect posteriors and at most one causal variant per trait per region. Multi-signal regions need conditional analysis/fine-mapping before interpretation.
4. The GUI's coloc comparison is the conventional five-hypothesis view obtained by collapsing H4C + H4D into H4. It is not a separate independent call to the external `coloc` R package.
5. Batch multi-region orchestration and LD-aware fine-mapping are not implemented in this initial GUI build. Analyze one harmonised region at a time.

## Requirements
- R >= 4.1
- Node.js LTS and npm (for Electron desktop shell)
- Internet access on first setup to install R and Node dependencies
- Windows 10/11 or a Linux desktop with a graphical session

This source project has not been compiled into a signed Windows installer or Linux AppImage in this environment. Build locally using the steps below.

## Windows setup
1. Install R and add `Rscript.exe` to PATH.
2. Install Node.js LTS.
3. Double-click `desktop/setup_windows.bat`.
4. Double-click `desktop/run_windows.bat`.

To build a Windows installer, open a terminal in `desktop/` and run:
```bash
npm run dist
```
The installer is written to `desktop/dist/`.

## Linux setup
1. Install R >= 4.1, Node.js LTS, npm, and a desktop environment.
2. Ensure `Rscript` is on PATH.
3. Run:
```bash
chmod +x desktop/setup_linux.sh desktop/run_linux.sh
./desktop/setup_linux.sh
./desktop/run_linux.sh
```
To build an AppImage/deb:
```bash
cd desktop
npm run dist
```

## Install as an R package (without Electron)
From the project root:
```bash
R CMD build DirColoc
R CMD INSTALL DirColoc_0.2.0.tar.gz
```
Then:
```r
library(DirColoc)
run_dircoloc_app()
```

## Core algorithm validation
Run from the project root:
```r
install.packages("testthat")
testthat::test_dir("DirColoc/tests/testthat")
```
