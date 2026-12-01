@echo off
cd /d "%~dp0\.."
Rscript scripts\setup.R
cd desktop
npm install
echo Setup finished. Run run_windows.bat to start DirColoc.
pause
