#!/usr/bin/env bash
# n8n Workflows Library installer stub — clones the upstream
# Zie619/n8n-workflows repo into ./src. Nothing is vendored into this
# repo (./src is git-ignored) and nothing is installed system-wide.
# Read any workflow node-by-node before importing it into a live n8n.
set -euo pipefail

cd "$(dirname "$0")"

if [ -d src ]; then
  echo "src/ already exists — delete it first if you want a fresh clone."
else
  echo "Cloning n8n-workflows from github.com/Zie619/n8n-workflows ..."
  git clone --depth 1 https://github.com/Zie619/n8n-workflows.git src
fi

echo "Done: ./src"
echo "Browse ./src/workflows by integration folder, or search online:"
echo "https://zie619.github.io/n8n-workflows"
