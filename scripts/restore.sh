#!/usr/bin/env bash
# EDGESERVER — restore from a backup made by scripts/backup.sh.
#
#   ./scripts/restore.sh ~/edgeserver-backups/edgeserver-backup-<ts>.tar.gz
#
# Stops the stack, restores config/ + .env + every volume snapshot in
# the tarball, then brings the stack back up (profiles come from
# COMPOSE_PROFILES in .env, written by install.sh).
set -euo pipefail
cd "$(dirname "$0")/.."

# Named volumes exactly as declared in docker-compose.yml.
VOLUMES="caddy-data caddy-config open-webui-data postgres-data n8n-data qdrant-data ollama-data nats-data"

[ $# -eq 1 ] || { echo "Usage: $0 <backup-tarball>"; exit 2; }
TARBALL="$1"
[ -f "$TARBALL" ] || { echo "Backup not found: $TARBALL"; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "Docker not found."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable — start Docker first."; exit 1; }

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
tar xzf "$TARBALL" -C "$STAGE"
[ -d "$STAGE/volumes" ] || { echo "Not an EDGESERVER backup (no volumes/ inside): $TARBALL"; exit 1; }

echo "== EDGESERVER restore =="
echo "Stopping the stack..."
docker compose down >/dev/null 2>&1 || true

echo "Restoring config + .env..."
[ -d "$STAGE/config" ] && cp -a "$STAGE/config/." config/
[ -f "$STAGE/docker-compose.yml" ] && cp -a "$STAGE/docker-compose.yml" docker-compose.yml
[ -f "$STAGE/.env" ] && cp -a "$STAGE/.env" .env

# Create the volumes (and containers) without starting anything, so
# every named volume exists before we write into it.
docker compose create >/dev/null

resolve_volume() {
  local key="$1" found=""
  found="$(docker volume ls -q --filter "label=com.docker.compose.volume=${key}" | head -n 1)"
  if [ -z "$found" ]; then
    found="$(docker volume ls -q | grep -E "(^|_)${key}$" | head -n 1 || true)"
  fi
  printf '%s' "$found"
}

for key in $VOLUMES; do
  snap="$STAGE/volumes/${key}.tar.gz"
  [ -f "$snap" ] || { echo "  skip ${key} (not in this backup)"; continue; }
  actual="$(resolve_volume "$key")"
  [ -n "$actual" ] || { echo "  FAIL ${key}: volume could not be resolved"; exit 1; }
  echo "  volume ${key} (${actual})"
  docker run --rm -v "${actual}:/data" -v "$STAGE/volumes:/backup:ro" alpine:3 \
    sh -c "find /data -mindepth 1 -delete 2>/dev/null; tar xzf /backup/${key}.tar.gz -C /data"
done

echo "Starting the stack..."
docker compose up -d
echo
echo "Restored from: $TARBALL"
echo "Run ./scripts/verify.sh to confirm every service is healthy."
