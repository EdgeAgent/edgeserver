# Deploy — install order for EDGESERVER

**Nothing here runs until Kevin approves the design.** This is the order
of work once he does; each phase lands working before the next starts.
Full reasoning: [../docs/stack-research-2026-12-02.md](../docs/stack-research-2026-12-02.md).

## Host prep (once)

1. Debian/Ubuntu Server on the XC-830; Docker + Compose plugin installed
2. 2 GB swap file (spike insurance under the per-container caps)
3. Tailscale joined; host reachable as `edgeserver` on LAN + tailnet
4. This repo cloned to the host; `.env` created from `../.env.example`
   and filled in on the host only

## Phases (Compose profiles in `../docker-compose.yml`)

| Phase | Command shape | Lands |
|---|---|---|
| 1 | `--profile phase1` | Caddy + Homepage skeleton; LiteLLM wired to the NVIDIA free tier and smoke-tested; Open WebUI `:slim` |
| 2 | `--profile phase2` | n8n + PostgreSQL + Qdrant; SearXNG; Ollama + the tiny model (`ollama pull qwen2.5:3b`) |
| 3 | `--profile phase3` | NATS + first satellite reporter on one device (the proof); `edge` service (System/Agents/Pipelines first, then all 12); dashboard; CLI |
| 4 | `--profile phase4` | Hermes moved in; Majordomo / Robot Orchestra pointed at the hub endpoint; existing loops registered on the bus |

## Smoke tests per phase

- **P1:** `curl` the gateway's model list; complete one chat in Open WebUI
  against `kimi-k3.1-pro`; force a fallback (bad key drill) and watch it
  degrade to OpenRouter free, then local-tiny
- **P2:** one n8n workflow that searches SearXNG and writes to Qdrant;
  load the tiny model, run one job, watch it unload on `keep_alive`
- **P3:** kill a satellite's reporter → stale at 3 missed heartbeats,
  down at 5, alert in the Heartbeat pane; all 12 panes live
- **P4:** Hermes completes a task end-to-end through the gateway and its
  state shows in the Agents pane throughout
