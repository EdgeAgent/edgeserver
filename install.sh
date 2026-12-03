#!/usr/bin/env bash
# EDGESERVER — one-command install.
#
#   git clone https://github.com/EdgeAgent/edgeserver.git
#   cd edgeserver && ./install.sh
#
# What it does, in order:
#   1. Checks for Docker + the Compose plugin (installs Docker via the
#      official script if it's missing and sudo is available).
#   2. Adds a 2 GB swap file if the host has none (spike insurance).
#   3. Creates .env from .env.example and auto-generates the local
#      service secrets (LiteLLM master key, Postgres password, n8n
#      password, SearXNG secret, NATS hub password). Provider API keys
#      stay blank — a blank key disables only that provider; fill them
#      in .env later and re-run this script (or `docker compose up -d`)
#      to apply. Then renders the host-local service configs from
#      their templates with the real values substituted (SearXNG
#      settings, Caddyfile, NATS server config) — compose mounts the
#      rendered files, never the templates, so no placeholder ships.
#   4. Brings up the hub by phase (default: phase 1 — proxy, front
#      door, model gateway, chat). Use --all for every phase, or
#      --phase N for a single phase. The chosen profiles are recorded
#      in .env as COMPOSE_PROFILES, so the boot service and
#      scripts/update.sh always target the phases this host runs.
#   5. Installs + enables the systemd boot service
#      (deploy/edgeserver.service) when systemd + sudo are available.
#   6. Runs scripts/verify.sh and prints where the front door is.
#
# Safe to re-run: it never overwrites an existing .env or regenerates
# secrets that already exist.
set -euo pipefail
cd "$(dirname "$0")"

PHASE="phase1"
for arg in "$@"; do
  case "$arg" in
    --all) PHASE="phase1 phase2 phase3 phase4" ;;
    --phase) ;; # value handled below
    --phase=*) v="${arg#--phase=}"; case "$v" in phase*) PHASE="$v" ;; *) PHASE="phase$v" ;; esac ;;
    [1-4]) ;; # bare number belonging to "--phase N" — handled below
    phase[1-4]) PHASE="$arg" ;;
    *) echo "Unknown option: $arg (use --all or --phase N)"; exit 2 ;;
  esac
done
# allow "--phase 2" form
prev=""
for arg in "$@"; do
  if [ "$prev" = "--phase" ]; then case "$arg" in phase*) PHASE="$arg" ;; *) PHASE="phase$arg" ;; esac; fi
  prev="$arg"
done

echo "== EDGESERVER install =="

# --- 1. Docker -------------------------------------------------------
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker not found — installing via the official script..."
  curl -fsSL https://get.docker.com | sudo sh
  sudo usermod -aG docker "$USER" || true
  echo "Docker installed. If this is your first Docker install, log out and back in, then re-run ./install.sh"
fi
docker compose version >/dev/null 2>&1 || { echo "Docker Compose plugin missing — install docker-compose-plugin and re-run."; exit 1; }
echo "Docker + Compose: OK"

# --- 2. Swap (best effort) -------------------------------------------
if [ "$(swapon --show 2>/dev/null | wc -l)" -eq 0 ] && [ ! -f /swapfile ]; then
  echo "No swap found — creating a 2 GB swap file..."
  sudo fallocate -l 2G /swapfile 2>/dev/null || sudo dd if=/dev/zero of=/swapfile bs=1M count=2048 status=none
  sudo chmod 600 /swapfile && sudo mkswap /swapfile >/dev/null && sudo swapon /swapfile || echo "Swap setup skipped (no sudo?) — continuing without it."
fi

# --- 3. .env + secrets ------------------------------------------------
gen() { openssl rand -hex 24 2>/dev/null || head -c 48 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
if [ ! -f .env ]; then
  cp .env.example .env
  echo ".env created from .env.example"
fi
fill_secret() {
  local key="$1"
  if grep -qE "^${key}=$" .env; then
    local val; val="$(gen)"
    sed -i "s|^${key}=$|${key}=${val}|" .env
    echo "Generated ${key}"
  fi
}
fill_secret LITELLM_MASTER_KEY
fill_secret POSTGRES_PASSWORD
fill_secret N8N_BASIC_AUTH_PASSWORD
fill_secret SEARXNG_SECRET
fill_secret NATS_HUB_PASSWORD
grep -qE '^N8N_BASIC_AUTH_USER=$' .env && sed -i 's|^N8N_BASIC_AUTH_USER=$|N8N_BASIC_AUTH_USER=edge|' .env || true
grep -qE '^NATS_HUB_USER=$' .env && sed -i 's|^NATS_HUB_USER=$|NATS_HUB_USER=hub|' .env || true

# --- 3b. Render host-local configs ------------------------------------
# Compose mounts the rendered files (all git-ignored — they carry real
# secrets/hostnames); the shipped templates keep placeholders only.
# Same render pattern as the systemd unit in step 5. Refreshed on every
# run from the current .env, so a changed value re-renders cleanly.
env_val() { grep -E "^$1=" .env | head -n1 | cut -d= -f2-; }

FRONT_DOOR_HOST="$(env_val FRONT_DOOR_HOST)"
if [ -z "$FRONT_DOOR_HOST" ]; then
  FRONT_DOOR_HOST="$(hostname -I 2>/dev/null | awk '{print $1}')"
  FRONT_DOOR_HOST="${FRONT_DOOR_HOST:-localhost}"
fi
sed "s|__FRONT_DOOR_HOST__|${FRONT_DOOR_HOST}|g" config/Caddyfile > config/Caddyfile.rendered
echo "Rendered config/Caddyfile.rendered (front door: ${FRONT_DOOR_HOST})"

sed "s|REPLACE-AT-INSTALL|$(env_val SEARXNG_SECRET)|g" config/searxng-settings.yml.example > config/searxng-settings.yml
echo "Rendered config/searxng-settings.yml (generated secret substituted)"

sed -e "s|__NATS_HUB_USER__|$(env_val NATS_HUB_USER)|g" \
    -e "s|__NATS_HUB_PASSWORD__|$(env_val NATS_HUB_PASSWORD)|g" \
    config/nats.conf.example > config/nats.conf.rendered
echo "Rendered config/nats.conf.rendered (NATS authorization block, hub credential substituted)"

# --- 4. Bring the hub up ----------------------------------------------
# Record the active profiles in .env: plain `docker compose` commands
# (the boot service, scripts/update.sh) read COMPOSE_PROFILES from
# .env, so they always match what this install runs. Not a secret —
# safe to refresh on every run.
PROFILES_CSV="$(echo $PHASE | tr ' ' ',')"
if grep -qE '^COMPOSE_PROFILES=' .env; then
  sed -i "s|^COMPOSE_PROFILES=.*|COMPOSE_PROFILES=${PROFILES_CSV}|" .env
else
  echo "COMPOSE_PROFILES=${PROFILES_CSV}" >> .env
fi
PROFILES=""
for p in $PHASE; do PROFILES="$PROFILES --profile $p"; done
echo "Starting profiles:${PROFILES}"
# shellcheck disable=SC2086
docker compose $PROFILES up -d

# --- 5. Boot service (best effort, idempotent) -------------------------
if command -v systemctl >/dev/null 2>&1 && [ -d /etc/systemd/system ] && sudo -n true 2>/dev/null; then
  sed "s|__INSTALL_DIR__|$PWD|g" deploy/edgeserver.service | sudo tee /etc/systemd/system/edgeserver.service >/dev/null
  sudo systemctl daemon-reload
  sudo systemctl enable edgeserver.service >/dev/null 2>&1 || true
  echo "Boot service: edgeserver.service installed + enabled"
else
  echo "Boot service: skipped (needs systemd + passwordless sudo) — the stack still restarts via Docker's unless-stopped policy."
  echo "  Manual install: sed \"s|__INSTALL_DIR__|$PWD|g\" deploy/edgeserver.service | sudo tee /etc/systemd/system/edgeserver.service && sudo systemctl daemon-reload && sudo systemctl enable edgeserver.service"
fi

# --- 6. Verify + where things are --------------------------------------
echo
./scripts/verify.sh || echo "(verify reported issues above — the stack is up; fix and re-run ./scripts/verify.sh)"
echo
echo "== EDGESERVER is up =="
echo "Front door (Homepage):  http://${FRONT_DOOR_HOST}/"
echo "Chat (Open WebUI):      via the front door"
echo "Model gateway (LiteLLM): internal to the hub network — reached through the chat UI (master key in .env)"
echo
echo "Operations: ./scripts/backup.sh · ./scripts/restore.sh <tarball> · ./scripts/update.sh · ./scripts/verify.sh"
echo "Next: add provider API keys to .env (blank = that provider is off),"
echo "then re-run ./install.sh --all to bring up every phase."
