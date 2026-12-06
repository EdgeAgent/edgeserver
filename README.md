# EDGESERVER

![Banner](assets/banner.png)

[![License: Proprietary](https://img.shields.io/badge/License-Proprietary-red.svg)](LICENSE)
[![Status](https://img.shields.io/badge/status-design%20complete%20%C2%B7%20install%20pending-orange.svg)](#status)
[![Hardware](https://img.shields.io/badge/hardware-Acer%20XC--830%20%C2%B7%208%20GB%20RAM-blue.svg)](#the-machine)
[![RAM budget](https://img.shields.io/badge/RAM%20budget-4.4%20GB%20steady%20%C2%B7%206.6%20GB%20peak-green.svg)](#ram-budget--proof-it-fits)
[![Sections](https://img.shields.io/badge/sections-12%20panes-blue.svg)](#the-12-sections--nothing-forgotten)
[![Inference](https://img.shields.io/badge/inference-all%20models%20%C2%B7%20frontier%20%2B%20free-brightgreen.svg)](#architecture)

**EDGESERVER is the always-on home for every agent Edge Agency runs** — a lightweight AI server and agent hub that lives on a small Acer desktop, hosts the agents, workflows, memory and tools in one place, and spreads light work across the other devices on the home network. It is deliberately **not** a local big-model box: the Acer orchestrates, and the heavy thinking happens on cloud APIs — **all of them, frontier paid tiers and free endpoints alike** (model policy set by Kevin, 2026-12-02: free is one lane, not the ceiling). One tiny local model is kept only for light and offline jobs.

**Status: design and research complete; nothing is installed yet.** The full requirements are in [docs/requirements-2026-12-02.md](docs/requirements-2026-12-02.md); the GitHub research sweep that picked every component — stars, licences, maintenance, measured RAM, and the CPU trap that eliminates the obvious alternatives — is in [docs/stack-research-2026-12-02.md](docs/stack-research-2026-12-02.md). Installation starts on approval, in the [build order](#build-order) below.

## Install — Windows, one click

Download **EdgeServer-Setup.exe**, drop it in the folder where EDGESERVER should live, and double-click it. No git clone, no bash: the installer opens a pane-style setup window — install steps with live status on the left, streaming command output on the right — and does the whole job:

1. Installs **Git**, **Docker Desktop** and **Tailscale** via `winget`, skipping anything already installed.
2. Clones this repo into a folder next to the exe.
3. Creates `.env`, auto-generates the local service secrets, and renders the host-local configs — the same steps `install.sh` runs on Linux, in the same order.
4. Starts Docker Desktop if the engine is not answering, waits for it, then brings the hub up (phase 1 by default; run `EdgeServer-Setup.exe --all` from a terminal for every phase, `--phase N` for a single phase).
5. Optionally — only if you answer Yes at its prompt, default No — enables the Windows OpenSSH Server so the machine can be reached over Tailscale later.

Safe to re-run: it never overwrites an existing `.env` and never regenerates existing secrets. If Docker Desktop asks for a reboot mid-install, reboot and run the exe again — it picks up where it left off. The installer source lives in [`installer/`](installer/) (Go, pure standard library).

Prefer the manual route? The same three installs as PowerShell one-liners, then the Linux-style flow below inside WSL or Git Bash:

```powershell
winget install --id Git.Git --silent --accept-package-agreements --accept-source-agreements
winget install --id Docker.DockerDesktop --silent --accept-package-agreements --accept-source-agreements
winget install --id Tailscale.Tailscale --silent --accept-package-agreements --accept-source-agreements
```

## Install — one command

```bash
git clone https://github.com/EdgeAgent/edgeserver.git && cd edgeserver && ./install.sh
```

`install.sh` checks for Docker (installing it via the official script if missing), adds a 2 GB swap file if the host has none, creates `.env` from the example and auto-generates the local service secrets, then brings the hub up phase by phase (phase 1 by default; `./install.sh --all` for everything). Provider API keys go in `.env` — a blank key disables only that provider. Safe to re-run; it never overwrites an existing `.env`.

## Operations

Day-to-day running lives in `scripts/` — four commands, all safe to re-run:

```bash
./scripts/backup.sh                          # every volume + config/ + .env → one timestamped tarball in ~/edgeserver-backups/
./scripts/restore.sh ~/edgeserver-backups/edgeserver-backup-<ts>.tar.gz
./scripts/update.sh                          # git pull + image pull + restart + verify
./scripts/verify.sh                          # the smoke test (see below)
```

- **Backup / restore** — backup snapshots all eight named volumes through a throwaway container (the stack keeps running) and bundles `config/`, `docker-compose.yml` and `.env` with them. The tarball contains `.env` — treat it as a secret. Restore stops the stack, writes everything back, and restarts it.
- **Update** — pulls the repo and the service images, restarts in place, then runs verify. The phases it touches come from `COMPOSE_PROFILES` in `.env`, which `install.sh` writes — an update never starts a phase the host doesn't run.
- **Verify** — the smoke test. The static half runs anywhere: the Compose file and the LiteLLM config must parse, and `.env` must carry every key `.env.example` names (key names only — values never print). The live half, when Docker is up, validates the rendered Compose config and reports each service's health against the same endpoints the Compose healthchecks probe.
- **Boot service** — `install.sh` also installs `deploy/edgeserver.service` (rendered with the real install path) and enables it where systemd + sudo allow: on boot, `docker compose up -d` in the install dir, on top of each service's own `unless-stopped` restart policy. Every service carries a healthcheck and json-file log rotation (10 MB × 3) in `docker-compose.yml`, so a sick service is visible in `docker compose ps` and logs can't eat the disk.

## The machine

| | |
|---|---|
| Host | Acer Aspire XC-830, hostname **EDGESERVER** |
| CPU | Intel Pentium Silver J5040 — 4 low-power cores, SSE4.2, **no AVX, no GPU** |
| RAM | 8 GB |
| Storage | 1 TB (≈15 GB used by this stack) |

Two hardware facts shape the whole design. **No GPU** means local inference of real models is off the table — a single 7B model would eat the entire machine. **No AVX** silently kills popular picks whose databases require it (MongoDB 5.0+ — which is why LibreChat's standard stack cannot run here at all). Every component below was chosen to fit inside those two facts.

## Architecture

The Acer is the **hub**: chat UI, model gateway, workflows, agent runtime, private search and memory all live on it as capped Docker services behind one reverse proxy. Every service that needs a model points at exactly **one** local endpoint — the LiteLLM gateway — which routes out to every configured provider: Anthropic, OpenAI, Google, Amazon Bedrock (Ergo), OpenRouter's full catalogue, the NVIDIA free tier, and the tiny local model. Devices around the house run tiny **satellite** reporters that register with the hub, heartbeat in, take small jobs (listeners, watchers, file drops — never inference), and are watched in return. A thin custom **`edge`** service aggregates the state of everything into one API; the **CLI** and the **12-pane dashboard** are two views of that API.

```mermaid
flowchart TB
    subgraph cloud["Cloud inference — the muscle (all models)"]
        NV["NVIDIA free tier<br/>Kimi K3.1 Pro · Nemotron 3 Ultra"]
        OR["OpenRouter — full catalogue<br/>paid + free, via OmniRoute"]
        FR["Frontier direct<br/>Claude · GPT · Gemini · Ergo on Bedrock"]
    end
    subgraph hub["EDGESERVER — the hub (Acer XC-830, 8 GB)"]
        CADDY["Caddy — only door in"]
        OWUI["Open WebUI :slim — chat"]
        LLM["LiteLLM — model gateway"]
        N8N["n8n — workflows"]
        HERMES["Hermes Agent — resident agent"]
        QD["Qdrant — memory / vectors"]
        SX["SearXNG — private search"]
        PG["PostgreSQL"]
        OLL["Ollama — tiny local model, on demand"]
        NATS["NATS — satellite bus"]
        EDGE["edge service — one state API"]
        DASH["Dashboard — 12 live CLI panes"]
    end
    subgraph sats["Satellites — home network devices"]
        S1["Reporter: register · heartbeat · small jobs"]
    end
    CADDY --> OWUI & N8N & DASH
    OWUI --> LLM
    N8N --> LLM & QD & SX
    HERMES --> LLM
    LLM --> NV & OR & FR & OLL
    N8N --> PG
    EDGE --> NATS & N8N & QD
    DASH --> EDGE
    S1 <-->|"LAN / Tailscale"| NATS
    NITRO["Nitro — ComfyUI + Kokoro (GPU work)"] -.->|"called over the network, not hosted"| LLM
```

Nothing already running gets replaced: n8n and Hermes Agent are already Edge Agency's; OmniRoute — Kevin's router — runs as a hub service behind the gateway (moved on-hub 2026-12-02 at his direction); ComfyUI and Kokoro stay on the Nitro and are *called* over the network; Majordomo, Robot Orchestra and Jarvis point at the hub's gateway and memory instead of each wiring their own providers.

## The stack

| Layer | Pick | Job |
|---|---|---|
| Reverse proxy | **Caddy** | Automatic HTTPS; the only exposed door |
| Front door | **Homepage** | One plain page linking every service |
| Chat UI | **Open WebUI `:slim`** | Chat against any OpenAI-compatible endpoint; tools, RAG, voice (~300 MB idle as slim vs ~900 MB full) |
| Model gateway | **LiteLLM** | One local OpenAI-compatible endpoint in front of every provider — frontier direct (Claude, GPT, Gemini, Ergo), OpenRouter's full catalogue, NVIDIA free tier; fallbacks in one config |
| Smart router | **OmniRoute** | Kevin's existing model router as a hub service behind LiteLLM — per-model routing, free-model rotation and failover across the providers it manages (added 2026-12-02 at Kevin's direction) |
| Workflows | **n8n** | Already the house workflow engine — the hub gives it a permanent home |
| Agent runtime | **Hermes Agent** + light Python agent services | The resident agent; frameworks (LangGraph / Pydantic AI class) are libraries, ~0 idle cost |
| Private search | **SearXNG** (+ Valkey cache) | Self-hosted metasearch; Open WebUI and n8n plug in natively |
| Vector / memory | **Qdrant** | Rust, smallest serious vector DB; agent memory store |
| Database | **PostgreSQL** (shared) | n8n's database; available to memory layers later |
| Tiny local inference | **Ollama**, on demand only | One 1–3B quantized model for light/offline jobs; unloads when idle |
| Distribution bus | **NATS** | Single Go binary (~20–40 MB); satellite registration, heartbeats, jobs, event streams |
| Host telemetry | **Glances** (API mode) | Host CPU/RAM/disk for the System pane |
| Mission control | **`edge` service + CLI + pane dashboard** | The one bespoke piece — see [the 12 sections](#the-12-sections--nothing-forgotten) |
| Security testing (toolkit) | **Open Suite** | Burp-style intercepting proxy + OWASP ZAP scanner for authorized web-app testing; a desktop AppImage in [`tools/`](tools/open-suite/), not a container service (added 2026-12-02 at Kevin's direction) |
| AI security scanning (toolkit) | **AI-Infra-Guard (A.I.G)** | Tencent Zhuque Lab's AI red-teaming platform — scans the hub's own AI services (Ollama, n8n), MCP servers, and agent skills for known vulns and tool poisoning; an on-demand Docker toolkit in [`tools/`](tools/ai-infra-guard/), not an always-on service (added 2026-12-02 at Kevin's direction) |
| Local AI studio (toolkit, satellite) | **Locally Uncensored** | One-click local AI studio (chat, coding agent, image, video) over Ollama/LM Studio/ComfyUI/vLLM backends; in [`tools/`](tools/locally-uncensored/) — **Nitro satellite only, never on the GPU-less hub** (added 2026-12-02 at Kevin's direction) |
| Learned-API reads (toolkit) | **API Anything** | Watches a site's own request once, then replays it as plain HTTP/JSON — cheap repeat reads (public records, listings, scans); reads only, in [`tools/`](tools/api-anything/) (added 2026-12-02 at Kevin's direction) |
| Phone control (toolkit, alpha) | **PhoneUse** | Drives an unmodified iPhone from Linux (AirPlay screen-in, Bluetooth HID taps, OCR); in [`tools/`](tools/phoneuse/) — alpha, dedicated/spare device only (added 2026-12-02 at Kevin's direction) |
| Phone control (toolkit) | **Phone Harness** | Agent control of a real phone (Android via adb, cloud phones; iPhone path needs a Mac — none here); in [`tools/`](tools/phone-harness/) — dedicated device only (added 2026-12-02 at Kevin's direction) |
| Lead scraping (toolkit) | **Google Maps Leads Scraper** | Local Maps lead extraction (30+ fields, CSV + local MCP) for the website-client, receptionist and SquaresUp lanes; in [`tools/`](tools/google-maps-leads-scraper/) — human pace only (added 2026-12-02 at Kevin's direction) |
| Workflow templates (toolkit) | **n8n Workflows Library** | Zie619/n8n-workflows — 4,343 importable n8n workflow JSONs (365 integrations, 15 categories, MIT) as the template shelf for the hub's n8n: client builds, Jarvis workflow building, reference; in [`tools/`](tools/n8n-workflows/) — read node-by-node before any import runs (added 2026-12-06 at Kevin's direction) |
| Phone mirroring (toolkit, Windows) | **iPhoneMirror** | RayrenSX/iPhoneMirror (GPL-3.0) — mirrors iPhone/iPad screen + system audio to a Windows PC over USB or AirPlay, OBS-clean window, optional touch control (iOS 17.4+); runs on the Nitro/Acer Windows side, never the Linux hub; in [`tools/`](tools/iphone-mirror/) — unsigned preview build that installs a USB kernel driver, official GitHub releases only (added 2026-12-06 at Kevin's direction) |

Why not a one-command bundle (ODS and friends)? They are GPU-first: their reason to exist is local inference, which is dead weight on this CPU. This stack composes the same blueprint from the mature upstream projects, in cloud-API mode, sized down. Full candidate-by-candidate comparison: [docs/stack-research-2026-12-02.md](docs/stack-research-2026-12-02.md).

## RAM budget — proof it fits

Docker memory caps are set at the budgeted numbers in [`docker-compose.yml`](docker-compose.yml), so no service can eat the machine. Measured figures come from independent Docker benchmarks cited in the research; the rest are conservative estimates capped at budget.

| Service | Cap | | Service | Cap |
|---|---:|---|---|---:|
| OS + Docker daemon | 800 MB | | Qdrant | 300 MB |
| Caddy | 60 MB | | SearXNG + Valkey | 350 MB |
| Homepage | 130 MB | | Ollama (idle) | 120 MB |
| Open WebUI `:slim` | 400 MB | | Hermes Agent | 450 MB |
| LiteLLM | 450 MB | | NATS | 40 MB |
| n8n | 650 MB | | Glances | 90 MB |
| PostgreSQL | 150 MB | | `edge` service | 150 MB |

- **Steady state: ≈ 4.4 GB of 8 GB** (incl. the OmniRoute router, capped at 200 MB)
- **Peak** (tiny 3B model loaded in Ollama): **≈ 6.6 GB — ~1.4 GB headroom**
- Safety valves: per-container caps, short Ollama `keep_alive` so the model unloads after a few idle minutes, 2 GB swap file as spike insurance

## The 12 sections — nothing forgotten

The dashboard is a grid of **twelve live CLI-style panes** — dark monospace panels streaming status tables and tail-like feeds over SSE from the `edge` service — so every part of the system can be watched working. The CLI exposes the same sections (`edge status`, `edge agents`, `edge vault`, …). Homepage stays the plain services front door; the pane dashboard is mission control. Same relationship as Jarvis: **the HUD is a view; EDGESERVER is where the map actually lives.**

| # | Section | Source of truth on the hub | Gap coverage |
|---|---|---|---|
| 1 | **System** | Glances API + Docker API + satellite telemetry | Fully covered |
| 2 | **Agents** | Agents publish state to NATS (`agent.<name>.state`) | Non-reporting agents get a supervisor shim that reports for them — none invisible |
| 3 | **Skills** | Filesystem index of the skills library + per-agent load config | File-watcher rebuilds the index live |
| 4 | **MCPs** | Connector registry + each connector's own status check, on a timer | No status API → TCP/process liveness probe; state never guessed |
| 5 | **Soul** | Canonical SOUL.md / IDENTITY.md copies on the hub | Pane shows presence/version/hash only; full text on explicit CLI read |
| 6 | **Heartbeat** | HEARTBEAT.md checks run by hub schedulers, visible ticks | Satellite/service-down watchdog alerts land here too |
| 7 | **Goals** | The goals records, read-only | Reflects the record, never an inferred status |
| 8 | **Deliverables** | Watched output dirs + completion events on NATS | File-watcher catches tools that never publish events |
| 9 | **Memory / Brain** | Memory index + Brain `graph.json` sync state + Qdrant stats | Reads the existing brain-sync job's state; doesn't re-implement it |
| 10 | **Connections** | Account-level connector checks + Tailscale peers + satellite registry | Same probe data as the MCPs pane, account/device view, no double cost |
| 11 | **Pipelines** | n8n API (active workflows, live executions) + timers + run logs | Off-n8n loops register as NATS publishers via the same shim pattern |
| 12 | **API Vault** | The hub's credential store | **Presence + health only** — a cheap authenticated ping per provider and known expiries (e.g. NVIDIA keys ~6 months). Values are never read by the dashboard, never sent over the API, never logged |

## Distribution — satellites

Every other device on the network can run a tiny reporter (small Python/Go agent, or Glances in server mode) that speaks to the hub's NATS bus over the LAN or Tailscale — no ports opened to the internet:

1. **Register** — on boot it publishes `sat.register` {name, device, OS, capabilities}; the hub records it and it appears in the System and Connections panes.
2. **Report** — every 15–30 s, `sat.<name>.heartbeat` {cpu, ram, disk, watcher states, last job result}; watchers publish events the moment they fire.
3. **Work** — small jobs arrive on `sat.<name>.task`, results return on `sat.<name>.result`. Light work only: listeners, watchers, scrapers, file drops — never inference.
4. **Be watched** — the hub's watchdog marks a satellite **stale after 3 missed heartbeats, down after 5**, and raises a Heartbeat-pane alert. Each satellite carries its own NATS credential, tracked by the Vault (presence/health only).

Protocol detail: [satellite/README.md](satellite/README.md).

## Repository layout

```
docker-compose.yml        The hub stack — every service capped at its budget number
.env.example              Variable names only. Real values live on the host, never in git
config/                   LiteLLM gateway config, Caddyfile, Homepage + SearXNG examples
edge/                     The bespoke layer: state API, CLI, 12-pane dashboard (built in phases)
satellite/                The satellite reporter protocol + per-device notes
hermes/                   How the existing Hermes Agent is packaged as a hub service
scripts/                  Day-to-day operations: backup, restore, update, verify (smoke test)
deploy/                   Install order and per-phase notes + the systemd boot service
docs/                     Requirements + the research that picked the stack
assets/                   Banner + icon (finished branding, Ink Navy / gold)
```

## Build order

On approval — each phase lands working before the next starts:

1. Docker + swap on EDGESERVER; Caddy + Homepage skeleton
2. LiteLLM wired to all providers with keys present (frontier direct, Ergo, OpenRouter, NVIDIA free tier), smoke-tested; Open WebUI `:slim`
3. n8n + PostgreSQL + Qdrant; SearXNG; Ollama tiny model
4. NATS + the first satellite reporter on one device, as the proof
5. `edge` service — System, Agents and Pipelines sections first
6. Remaining nine sections; **the dashboard ships when all 12 panes are live**, not pane-by-pane over weeks
7. `edge` CLI; Hermes and the existing loops registered on the bus

## Status

- ✅ Requirements locked (2026-12-02) — [docs/requirements-2026-12-02.md](docs/requirements-2026-12-02.md)
- ✅ Stack research complete, every component verified against its GitHub repo (2026-12-02) — [docs/stack-research-2026-12-02.md](docs/stack-research-2026-12-02.md)
- ✅ This repository: README, branding, Compose skeleton, config examples, component scaffolding
- ⏳ Installation on EDGESERVER — waits on approval of the design
- ⏳ GitHub push — waits on the empty `edgeserver` repo being created; this local repo is committed and ready

## Safety notes

- **No credentials in this repo, ever.** Config files carry placeholders and environment-variable references only; `.env` and key files are git-ignored. The API Vault section reports presence and health — never values.
- **Nothing is exposed to the internet.** Only Caddy is reachable, on the LAN/Tailscale; satellites never take inbound connections from outside the network.
- **The free tiers are prototyping fuel.** NVIDIA's free tier is rate-limited (~40 RPM), evaluation-terms, and NVIDIA records inputs/outputs — never route private or client data through it. Frontier providers are the default for real work; the gateway's fallback chains (frontier → free tier → tiny local model) keep the hub running when any one provider throttles or goes down.

## Licence

Proprietary — © 2026 Edge Agency, all rights reserved. See [LICENSE](LICENSE).
