@echo off
setlocal EnableExtensions
title DirColoc 0.2.1 - Local Windows Installer Builder

echo.
echo ============================================================
echo   DirColoc 0.2.1 - Local Windows Standalone Build
echo ============================================================
echo.
echo This builds the Windows installer locally.
echo GitHub is NOT required.
echo The final installer is intended to include its own R runtime.
echo.

cd /d "%~dp0"

set "R_HOME="
for /f "delims=" %%I in ('where Rscript.exe 2^>nul') do (
  set "RSCRIPT=%%I"
  goto :found_rscript
)

:check_registry
for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\R-core\R" /v InstallPath 2^>nul ^| find "InstallPath"') do set "R_HOME=%%B"
if defined R_HOME goto :check_node
echo [ERROR] R was not found on this build computer.
echo.
echo Install 64-bit R from:
echo https://cran.r-project.org/bin/windows/base/
echo Then close this window and double-click BUILD_DIRCOLOC_WINDOWS.bat again.
echo.
pause
exit /b 1

:found_rscript
for %%I in ("%RSCRIPT%") do set "R_BIN=%%~dpI"
for %%I in ("%R_BIN%..") do set "R_HOME=%%~fI"

:check_node
where node.exe >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Node.js was not found on this build computer.
  echo.
  echo Install Node.js LTS from:
  echo https://nodejs.org/
  echo Then close this window and double-click BUILD_DIRCOLOC_WINDOWS.bat again.
  echo.
  pause
  exit /b 1
)

where npm.cmd >nul 2>nul
if errorlevel 1 (
  echo [ERROR] npm was not found. Reinstall Node.js LTS and ensure npm is included.
  pause
  exit /b 1
)

echo [1/3] Build prerequisites detected.
echo R_HOME=%R_HOME%
node --version
npm --version
echo.

echo [2/3] Building installer. This may take several minutes.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\windows\build-installer.ps1" -RHome "%R_HOME%"
if errorlevel 1 (
  echo.
  echo [BUILD FAILED] Review the messages above.
  pause
  exit /b 1
)

echo.
echo [3/3] Build completed.
echo.
if exist "%~dp0desktop\dist\DirColoc-Setup-0.2.1-x64.exe" (
  echo Installer:
  echo %~dp0desktop\dist\DirColoc-Setup-0.2.1-x64.exe
  start "" "%~dp0desktop\dist"
) else (
  echo The expected installer was not found. Check desktop\dist.
  pause
  exit /b 1
)
echo.
echo You can now copy the EXE to another Windows 10/11 x64 computer.
echo The recipient should not need to install R or Node.js.
echo.
pause
exit /b 0
