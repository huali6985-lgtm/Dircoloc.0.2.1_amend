# Automated Windows build — no local PowerShell required

The repository includes `.github/workflows/windows-installer.yml`.

## One-time repository setup
1. Create a GitHub repository for this project.
2. Upload/push the contents of this project folder to the repository's `main` branch.
3. In GitHub, open **Actions** and enable workflows if GitHub prompts you.
4. Open **Build DirColoc 0.2.1 Windows Installer**.

## Trigger the build without running PowerShell locally
- Open **Actions** → **Build DirColoc 0.2.1 Windows Installer** → **Run workflow**.
- Select the `main` branch and click **Run workflow**.
- GitHub provisions a Windows x64 runner, installs Node.js and R, bundles R plus its private package library, and builds the NSIS installer.
- When the run finishes successfully, open the workflow run and download the artifact named `DirColoc-0.2.1-Windows-x64-Installer`.
- The artifact contains `DirColoc-Setup-0.2.1-x64.exe`.

## Optional tagged release
Push a Git tag named `v0.2.1` to trigger the same build. On a tag-triggered run, the workflow also attaches the EXE to the corresponding GitHub Release.

## What this automates
The Windows GitHub-hosted runner performs the PowerShell build script on your behalf. You do not need PowerShell, R, Node.js, or an R development environment on your own computer to trigger or download the installer. The final installed application is intended to include its own R runtime.

## Important status
The workflow file and build configuration are included in this source project, but the workflow has not yet run on GitHub. Therefore no Windows EXE has been built or verified yet. A successful GitHub Actions run is required before distributing the installer.
