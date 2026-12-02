#!/usr/bin/env bash
# EDGESERVER — update.
#
#   ./scripts/update.sh
#
# Pulls the latest repo state, pulls the latest service images,
# restarts the stack in place, then runs the smoke test. Profiles
# come from COMPOSE_PROFILES in .env (written by install.sh), so an
# update touches exactly the phases this host runs.
#
# Take a backup first if the update matters: ./scripts/backup.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== EDGESERVER update =="
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Pulling the repo..."
  git pull --ff-only
else
  echo "Not a git checkout — skipping the repo pull."
fi

echo "Pulling service images..."
docker compose pull

echo "Restarting the stack..."
docker compose up -d

echo
"$(dirname "$0")/verify.sh"
echo
echo "Update complete."
