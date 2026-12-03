#!/usr/bin/env bash
# EDGESERVER — smoke test / verify.
#
#   ./scripts/verify.sh
#
# Static half (runs anywhere, no Docker needed):
#   - docker-compose.yml parses as YAML
#   - config/litellm_config.yaml parses as YAML
#   - .env carries every key .env.example names, and the generated
#     local secrets are non-empty — key NAMES only, values never print
#
# Live half (only when the Docker daemon answers):
#   - `docker compose config` validates the rendered stack
#   - per-service health for every running edgeserver-* container
#
# When Docker is absent the live half is skipped with a clear note —
# that is a pass on a build/checkout machine, not a failure.
set -uo pipefail
cd "$(dirname "$0")/.."

FAIL=0
ok()   { echo "  OK   $1"; }
bad()  { echo "  FAIL $1"; FAIL=1; }
note() { echo "  --   $1"; }

echo "== EDGESERVER verify =="

echo "[static]"
if command -v python3 >/dev/null 2>&1; then
  for f in docker-compose.yml config/litellm_config.yaml; do
    if python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" "$f" 2>/dev/null; then
      ok "$f parses as YAML"
    else
      bad "$f does not parse as YAML"
    fi
  done
else
  note "python3 not found — YAML parse checks skipped"
fi

if [ -f .env ]; then
  # Key names only — values are never read into output.
  missing=0
  while IFS= read -r key; do
    [ -n "$key" ] || continue
    if ! grep -qE "^${key}=" .env; then
      bad ".env is missing key ${key} (named in .env.example)"
      missing=1
    fi
  done <<EOF
$(grep -oE '^[A-Z][A-Z0-9_]*=' .env.example | tr -d '=')
EOF
  [ "$missing" -eq 0 ] && ok ".env carries every key named in .env.example"
  for key in LITELLM_MASTER_KEY POSTGRES_PASSWORD N8N_BASIC_AUTH_PASSWORD SEARXNG_SECRET NATS_HUB_PASSWORD; do
    if grep -qE "^${key}=.+" .env; then
      ok "local secret ${key} is set (value not shown)"
    else
      bad "local secret ${key} is empty — re-run ./install.sh to generate it"
    fi
  done
else
  note ".env not present — expected off-host (checkout/build machine); key checks skipped"
fi

# Rendered host-local configs: when install.sh has rendered them, none
# may still carry its template placeholder — that is the exact failure
# the 2026-12-02 gap pass closed. Absent files are an off-host note,
# same as .env above.
for pair in "config/searxng-settings.yml REPLACE-AT-INSTALL" \
            "config/Caddyfile.rendered __FRONT_DOOR_HOST__" \
            "config/nats.conf.rendered __NATS_HUB_"; do
  rfile="${pair%% *}"; token="${pair##* }"
  if [ -f "$rfile" ]; then
    if grep -qF "$token" "$rfile"; then
      bad "$rfile still carries placeholder ${token} — re-run ./install.sh to re-render"
    else
      ok "$rfile rendered (no template placeholder)"
    fi
  else
    note "$rfile not present — rendered by ./install.sh on the host; check skipped"
  fi
done

echo "[live]"
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  if docker compose config -q >/dev/null 2>&1; then
    ok "docker compose config validates"
  else
    bad "docker compose config failed — run it by hand to see the error"
  fi

  found=0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    found=1
    name="${line%% *}"; rest="${line#* }"
    state="${rest%% *}"; health="${rest#* }"
    if [ "$state" != "running" ]; then
      bad "${name}: container state is ${state}"
    elif [ "$health" = "no-healthcheck" ]; then
      note "${name}: running (no healthcheck defined)"
    elif [ "$health" = "healthy" ]; then
      ok "${name}: healthy"
    else
      bad "${name}: health is ${health}"
    fi
  done <<EOF
$(for c in $(docker ps -a --filter "name=edgeserver-" --format '{{.Names}}'); do
    st="$(docker inspect -f '{{.State.Status}}' "$c")"
    he="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "$c")"
    echo "$c $st $he"
  done)
EOF
  [ "$found" -eq 0 ] && note "no edgeserver-* containers exist yet — stack not started on this host"
else
  note "Docker daemon not reachable — live checks skipped (static half only)"
fi

echo
if [ "$FAIL" -eq 0 ]; then
  echo "VERIFY: PASS"
else
  echo "VERIFY: FAIL — see FAIL lines above"
  exit 1
fi
