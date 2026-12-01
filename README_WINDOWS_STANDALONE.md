# DirColoc 0.2.1 — Windows Portable / Standalone Installer

## Goal
End users do not need to install R, RStudio, Node.js or Shiny. The installer bundles:
- a complete 64-bit R installation copied from the build machine;
- a private R package library containing shiny, DT and ggplot2 and their dependencies;
- the DirColoc 0.2.1 package source and Shiny application;
- the Electron desktop shell.

The DirColoc 0.1.1 algorithm source is retained in `DirColoc/R/dircoloc_abf.R`.

## Build machine requirements
- Windows 10/11 x64
- 64-bit R installed
- Node.js LTS + npm
- Internet access for first-time CRAN and npm dependency installation
- PowerShell
- Visual Studio Build Tools are generally not required for Electron packaging, but some R packages may need binaries available from CRAN.

## Build the installer
Open PowerShell in the project root and run:
```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\windows\build-installer.ps1
```
If R is installed in a non-standard location:
```powershell
.\scripts\windows\build-installer.ps1 -RHome "C:\Program Files\R\R-4.5.2"
```
The script copies the full R installation into `staging/r-runtime`, installs GUI dependencies and DirColoc itself into `staging/r-library`, stages the application, and invokes electron-builder.
Expected output:
`desktop/dist/DirColoc-Setup-0.2.1-x64.exe`

## Important packaging note
This project source was prepared in a non-Windows build environment. A native Windows installer has NOT been built or tested here. Run the build script on a Windows x64 machine. After building, test the installer on a clean Windows VM that has no R, RStudio or Node.js installed.

## First-run test checklist
1. Install on a clean Windows 10/11 x64 VM without R.
2. Launch DirColoc from the desktop shortcut.
3. Confirm the app opens without requiring an R installation.
4. Import two small GWAS CSV files with SNP, beta, SE and allele columns.
5. Validate SNP overlap and allele harmonisation.
6. Run DirColoc and compare output to the same input run in DirColoc 0.1.1.
7. Export regional summary CSV, SNP CSV, TXT report and PDF plot.
8. Confirm logs are written under the user's application data directory.

## Scientific limitations
- The core method still assumes harmonised effect alleles, independent marginal effect posteriors, and at most one causal variant per trait per region.
- Ambiguous A/T and C/G SNPs are excluded by the GUI when allele columns are provided.
- If allele columns are absent, the user must explicitly confirm that beta directions are already harmonised.
- The "conventional coloc view" collapses H4C and H4D; it is not an independent execution of the external coloc package.
- Multi-region batch orchestration and multi-signal fine-mapping are not part of this build.

## R package use (optional for developers)
The R package can still be built and installed by developers:
```r
install.packages("DirColoc_0.2.1.tar.gz", repos=NULL, type="source")
library(DirColoc)
run_dircoloc_app()
```


## Build automatically on GitHub (no local PowerShell)
See `AUTOMATED_WINDOWS_BUILD.md`. Push the project to GitHub, then use Actions → Build DirColoc 0.2.1 Windows Installer → Run workflow. Download the EXE from the workflow's Artifacts section after a successful run. The workflow has not yet run, so the EXE is not yet available.


## 本地一键构建（不使用 GitHub）
在 Windows 10/11 x64 构建电脑上安装 64 位 R 和 Node.js LTS 后，直接双击项目根目录的 `BUILD_DIRCOLOC_WINDOWS.bat`。无需手动打开 PowerShell 或输入命令。详细说明见 `LOCAL_WINDOWS_BUILD_CN.md`。
