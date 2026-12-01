#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
Rscript scripts/setup.R
cd desktop
npm install
echo "Setup finished. Run ./run_linux.sh to start DirColoc."
