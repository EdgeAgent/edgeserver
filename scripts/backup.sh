#!/usr/bin/env bash
# EDGESERVER — backup.
#
#   ./scripts/backup.sh
#
# Snapshots every named Docker volume in docker-compose.yml, plus
# config/, docker-compose.yml and .env, into one timestamped tarball:
#
#   ${EDGESERVER_BACKUP_DIR:-~/edgeserver-backups}/edgeserver-backup-<ts>.tar.gz
#
# Volumes are read through a throwaway alpine container mounted
# read-only, so the stack does not need to stop. .env rides along
# inside the tarball — treat the file as a secret.
set -euo pipefail
cd "$(dirname "$0")/.."

# Named volumes exactly as declared in docker-compose.yml.
VOLUMES="caddy-data caddy-config open-webui-data postgres-data n8n-data qdrant-data ollama-data nats-data"

command -v docker >/dev/null 2>&1 || { echo "Docker not found — nothing to back up."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable — start Docker first."; exit 1; }

BACKUP_ROOT="${EDGESERVER_BACKUP_DIR:-$HOME/edgeserver-backups}"
TS="$(date +%Y%m%d-%H%M%S)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$BACKUP_ROOT" "$STAGE/volumes"

# Resolve a compose volume key to the real Docker volume name
# (compose labels it; fall back to <project>_<key> / bare key).
resolve_volume() {
  local key="$1" found=""
  found="$(docker volume ls -q --filter "label=com.docker.compose.volume=${key}" | head -n 1)"
  if [ -z "$found" ]; then
    found="$(docker volume ls -q | grep -E "(^|_)${key}$" | head -n 1 || true)"
  fi
  printf '%s' "$found"
}

echo "== EDGESERVER backup =="
for key in $VOLUMES; do
  actual="$(resolve_volume "$key")"
  if [ -z "$actual" ]; then
    echo "  skip ${key} (volume not created yet)"
    continue
  fi
  echo "  volume ${key} (${actual})"
  docker run --rm -v "${actual}:/data:ro" -v "$STAGE/volumes:/backup" alpine:3 \
    tar czf "/backup/${key}.tar.gz" -C /data . >/dev/null
done

cp -a config "$STAGE/config"
cp -a docker-compose.yml "$STAGE/docker-compose.yml"
if [ -f .env ]; then cp -a .env "$STAGE/.env"; else echo "  note: no .env on this host — backup carries config only"; fi

OUT="$BACKUP_ROOT/edgeserver-backup-${TS}.tar.gz"
tar czf "$OUT" -C "$STAGE" .
echo
echo "Backup written: $OUT"
du -h "$OUT" | awk '{print "Size:           " $1}'
