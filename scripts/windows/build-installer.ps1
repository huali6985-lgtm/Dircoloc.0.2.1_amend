param(
  [string]$RHome = "",
  [switch]$SkipNpmInstall
)
$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$Stage = Join-Path $ProjectRoot "staging"
$RRuntime = Join-Path $Stage "r-runtime"
$RLibrary = Join-Path $Stage "r-library"
$AppStage = Join-Path $Stage "dircoloc-app"

Write-Host "=== DirColoc 0.2.1 Windows standalone build ==="
if (-not $RHome) {
  $RHome = $env:R_HOME
}
if (-not $RHome -or -not (Test-Path $RHome)) {
  $rscriptCmd = Get-Command Rscript.exe -ErrorAction SilentlyContinue
  if (-not $rscriptCmd) { throw "R not found on build machine. Install 64-bit R and set R_HOME." }
  $RHome = Split-Path (Split-Path $rscriptCmd.Source -Parent) -Parent
}
Write-Host "Using build R_HOME: $RHome"
if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $RRuntime,$RLibrary,$AppStage | Out-Null

# Copy complete R installation. This is what removes the end-user R prerequisite.
robocopy $RHome $RRuntime /E /COPY:DAT /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Failed to copy R runtime (robocopy exit $LASTEXITCODE)." }

# Install GUI packages into a private library, then copy it into the installer.
$env:R_LIBS_USER = $RLibrary
$Rscript = Join-Path $RHome "bin/Rscript.exe"
if (-not (Test-Path $Rscript)) { $Rscript = Join-Path $RHome "bin/x64/Rscript.exe" }
if (-not (Test-Path $Rscript)) { throw "Could not locate Rscript.exe under $RHome." }
& $Rscript --vanilla -e "dir.create(Sys.getenv('R_LIBS_USER'), recursive=TRUE, showWarnings=FALSE); install.packages(c('shiny','DT','ggplot2'), lib=Sys.getenv('R_LIBS_USER'), repos='https://cloud.r-project.org')"
if ($LASTEXITCODE -ne 0) { throw "Failed to install R GUI dependencies." }

# Install the DirColoc package itself into the bundled private library.
$RCmd = Join-Path $RHome "bin/Rcmd.exe"
if (-not (Test-Path $RCmd)) { $RCmd = Join-Path $RHome "bin/x64/Rcmd.exe" }
if (-not (Test-Path $RCmd)) { throw "Could not locate Rcmd.exe under $RHome." }
& $RCmd INSTALL --library=$RLibrary (Join-Path $ProjectRoot "DirColoc")
if ($LASTEXITCODE -ne 0) { throw "Failed to install DirColoc into the bundled R library." }

# Stage package sources and Shiny app.
Copy-Item (Join-Path $ProjectRoot "DirColoc") $AppStage -Recurse -Force
New-Item -ItemType Directory -Force -Path (Join-Path $AppStage "desktop") | Out-Null
Copy-Item (Join-Path $ProjectRoot "desktop/launch.R") (Join-Path $AppStage "desktop/launch.R") -Force

# Ensure Electron is installed and build the NSIS installer.
Push-Location (Join-Path $ProjectRoot "desktop")
try {
  if (-not $SkipNpmInstall) { npm install }
  npm run dist:win
  if ($LASTEXITCODE -ne 0) { throw "electron-builder failed." }
} finally { Pop-Location }

Write-Host "Build completed. Installer should be under desktop/dist/."
