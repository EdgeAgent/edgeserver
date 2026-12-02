# EDGESERVER — Lightweight AI Server / Agent Hub: GitHub Research & Stack Design

**Date:** 2026-12-02 · **Research only — nothing installed. Kevin approves before anything touches EDGESERVER.**
**Target hardware:** Acer Aspire XC-830 "EDGESERVER" — Intel Pentium Silver J5040 (4-core, Gemini Lake Refresh), 8 GB RAM, 1 TB storage, integrated graphics, **no GPU**.

All star counts, licences and maintenance status below were pulled from the actual GitHub repos (GitHub connector / repo pages / LICENSE files) on 2026-12-02 — not from blog posts.

---

## The verdict up front

**Build the hub as a hand-picked Docker Compose stack, not a one-command bundle.** Every all-in-one bundle on GitHub is designed GPU-first; on the Acer their core feature (local inference) is dead weight. The winning design: the Acer runs **orchestration only** — chat UI, agent runtime, workflows, search, memory — while the actual thinking happens on free cloud APIs (NVIDIA's free tier + OpenRouter via OmniRoute), with one tiny local model kept for light/offline jobs.

**Recommended stack ("EDGESERVER Hub"):**

| Layer | Pick | Why |
|---|---|---|
| Front door / dashboard | **Homepage** (gethomepage/homepage) | One page linking every service; ~115 MB RAM measured idle |
| Reverse proxy | **Caddy** | Automatic HTTPS, tiny footprint, one config file |
| Chat UI | **Open WebUI `:slim` image** | The standard; ~300 MB idle as slim vs ~900 MB full image; talks to any OpenAI-compatible endpoint |
| Model gateway | **LiteLLM** | One local OpenAI-compatible endpoint in front of NVIDIA free tier + OpenRouter/OmniRoute; every other service points at it |
| Workflows | **n8n** (already Kevin's) | He already builds in n8n; measured 412 MB idle / ~607 MB working |
| Agent runtime | **Hermes Agent** (already Kevin's) + light Python agent services (Pydantic AI / LangGraph class) | His agents move in as services; frameworks are libraries, near-zero idle cost |
| Private search | **SearXNG** | The standard self-hosted metasearch; agents and Open WebUI both plug into it |
| Vector / memory store | **Qdrant** | Rust, smallest serious vector DB; also the store n8n's own starter kit ships |
| Database | **PostgreSQL** (shared) | n8n's database; also there if a memory layer wants it later |
| Tiny local inference | **Ollama**, on-demand only | One 1–3B quantized model for light/offline jobs; unloaded when idle |

**Steady-state RAM: ≈ 3.9 GB of 8 GB. Peak with the tiny local model loaded: ≈ 6.1 GB. ~1.9 GB headroom at peak.** Full budget in §5.

**Runner-up:** the official **n8n Self-hosted AI Starter Kit** (Apache-2.0 template: n8n + Ollama + Qdrant + PostgreSQL), CPU profile, trimmed — same bones, less complete (no chat UI, search, gateway or dashboard until you add them, which lands you back at the recommended stack).

---

## 1. Hardware reality check (this decides everything)

- **No GPU** → any component whose core job is local inference of real models is disqualified as the hub's brain. A 7–8B model needs ~8 GB RAM *on its own* on CPU — the entire machine.
- **No AVX** → the J5040 (Gemini Lake Refresh) has SSE4.2 but **no AVX/AVX2**. This silently kills some popular picks: **MongoDB 5.0+ requires AVX and will not run on this CPU** (this alone disqualifies LibreChat's standard stack — see §3c). llama.cpp/Ollama official images still run (generic x86-64 builds), just slower — fine for a 1–3B model.
- **4 low-power cores** → favour Rust/Go/single-process Node services; avoid JVM stacks and multi-service Python platforms.
- **1 TB disk** → not a constraint. Images + one small model ≈ 15 GB.

---

## 2. The reel's "ODS" — what it actually is

The reel checks out as a real project: **Osmantic/ODS** (Osmantic Deployment System), github.com/Osmantic/ODS — **7,992 stars, Apache-2.0** (LICENSE verified), actively updated (repo pushed 2026-12-02). It one-command-installs Ollama/llama.cpp + Open WebUI + n8n + ComfyUI + LiteLLM + voice tools, auto-detects the GPU, picks a model for the hardware — and notably ships **Hermes Agent as its default agent**, which Kevin already runs.

**Verdict for the Acer: don't install it there.** It's GPU-tier-first: its reason to exist is local inference + ComfyUI, both useless on a J5040 with no GPU, and the project is young (repo created 2026-02-09). It does have a `--cloud` mode, but then it's a heavier, younger way to assemble the same parts this report composes directly from the mature upstream projects. **ODS is the right candidate later for the Nitro** (if its GPU is ever confirmed) — and the recommended stack below deliberately mirrors ODS's blueprint, in cloud-API mode, sized down.

---

## 3. Candidates by layer (verified 2026-12-02)

### (a) All-in-one bundles / one-command stacks

| Project | Stars | Licence | Status | Fit on Acer |
|---|---|---|---|---|
| Osmantic/ODS | 7,992 | Apache-2.0 | Active, but repo created 2026-02 — young | ✗ GPU-first; see §2. Nitro candidate |
| n8n-io/self-hosted-ai-starter-kit | 15,417 | Apache-2.0 | Active | ◐ Best official template (n8n+Ollama+Qdrant+Postgres); CPU profile exists; incomplete as a "hub" alone → runner-up |
| Mintplex-Labs/anything-llm | 68,857 | MIT | Active | ✗ Desktop-first all-in-one (UI+RAG+agents in one ~1.5–2 GB+ app); duplicates layers, heavier than the sum of the picked parts |
| mudler/LocalAI | 50,654 | MIT | Active | ✗ It's an inference server — the one job the Acer shouldn't do |
| khoj-ai/khoj | 38,326 | AGPL-3.0 | Active | ✗ Personal "second brain" app; heavier Python stack, overlaps Open WebUI + Qdrant |

### (b) Agent frameworks / runtimes (API-model driven)

These are mostly **libraries, not servers** — they cost ~0 RAM idle and run inside a small service container when working. That's exactly right for this box.

| Project | Stars | Licence | Status | Note |
|---|---|---|---|---|
| NousResearch/hermes-agent | 267,696 | MIT (per Kevin's teardown) | Active | **Already Kevin's.** The hub's resident agent — runs as one Python service |
| langchain-ai/langgraph | 45,714 | MIT | Active | Best-in-class orchestration library for stateful agents |
| pydantic/pydantic-ai | 21,504 | MIT | Active | Lightest serious option; type-safe, minimal deps |
| crewAIInc/crewAI | 61,440 | MIT-style (LICENSE verified as crewAI copyright/MIT terms) | Active | Multi-agent crews; fine as a library |
| huggingface/smolagents | 30,629 | Apache-2.0 | Active | Minimal code-agent library from HF |
| openai/openai-agents-python | 30,986 | MIT | Active | Light SDK; good for OpenAI-compatible endpoints (incl. NVIDIA free tier) |
| agent0ai/agent-zero | 20,042 | MIT | Active | A *server-style* agent (Docker, web UI) ~1–2 GB class — optional later, not day one |
| letta-ai/letta | 25,620 | Apache-2.0 | Active | Stateful memory agents, but its server stack (server + Postgres + embeddings) is ~1.5 GB+ — phase 2 / Nitro, not day one |
| microsoft/autogen | 61,966 | MIT | **Repo archived** | Superseded by Microsoft Agent Framework — don't start new work on it |
| Significant-Gravitas/AutoGPT | 188,251 | — | Active | Full platform, multi-GB — far too heavy for 8 GB |
| reworkd/AgentGPT | 36,269 | — | **Repo archived** | Dead — avoid |

### (c) Chat UIs

| Project | Stars | Licence | RAM | Fit |
|---|---|---|---|---|
| open-webui/open-webui | 160,051 | Open WebUI License (BSD-style + branding clause) | **~300 MB idle (`:slim`), ~900 MB (full)** — measured | ✅ **Pick.** Slim image + external gateway = the light config. Built-in tools, web search (SearXNG), RAG, voice |
| LibreChat-AI/LibreChat | 47,758 | MIT | ~2.5–3.5 GB (app + MongoDB + Meilisearch + rag-api) | ✗ **MongoDB requires AVX — the J5040 doesn't have it.** Disqualified on this CPU, not just heavy |
| lobehub/lobe-chat | (lookup failed twice via API; well-known large project) | MIT-style | Light (Next.js) | ◐ Viable spare UI; Open WebUI wins on features Kevin uses (tools/RAG/voice) |

### (d) Workflow engines

| Project | Stars | Licence | RAM | Fit |
|---|---|---|---|---|
| n8n-io/n8n | 212,843 | Sustainable Use License (fair-code) | **412 MB idle / ~607 MB working** — measured | ✅ **Pick — already Kevin's.** His workflows, skills and habits all live here |
| node-red/node-red | 23,913 | Apache-2.0 | ~100 MB class | ◐ Lightest option; keep as a spare for tiny always-on automations if n8n ever feels heavy |
| activepieces/activepieces | 25,842 | MIT core + EE parts | Heavier (app + Postgres + Redis) | ✗ Duplicates n8n for more RAM |
| huginn/huginn | 50,687 | MIT | Moderate (Ruby + MySQL) | ✗ Agent-style monitors, but a second automation stack to maintain |
| FlowiseAI/Flowise | 55,613 | — | ~1 GB+ Node | ✗ GitHub API reports the repo **archived**; also duplicates n8n's AI nodes |
| langflow-ai/langflow | 157,066 | MIT | ~2 GB+ Python | ✗ Visual agent builder, far too heavy for this box |

### (e) Private search

| Project | Stars | Licence | Fit |
|---|---|---|---|
| searxng/searxng | 40,096 | AGPL-3.0 | ✅ **Pick.** The standard; ~250–350 MB with its Valkey cache; Open WebUI and n8n both integrate natively |

### (f) Memory / vector stores

| Project | Stars | Licence | Fit |
|---|---|---|---|
| qdrant/qdrant | 35,855 | Apache-2.0 | ✅ **Pick.** Rust, ~150–300 MB at hub scale; the store n8n's own starter kit ships |
| mem0ai/mem0 | 69,931 | Apache-2.0 | ◐ Memory *layer* (library mode, writes into Qdrant) — good phase-2 add for agent long-term memory; skip its standalone server |
| trychroma/chroma | (repo page rendered inconsistent data in this pass; licence confirmed) | Apache-2.0 | ◐ Fine, but Python and heavier than Qdrant for the same job |
| lancedb/lancedb | 12,026 | Apache-2.0 | ◐ Embedded; good inside a single app, less useful as a shared hub service |
| asg017/sqlite-vec | 8,291 | MIT | ◐ Zero-service option if Qdrant ever feels like overkill |
| Weaviate / Milvus | — | — | ✗ Multi-service / JVM-class footprints — too heavy for 8 GB |

### Supporting pieces

| Project | Stars | Licence | Role |
|---|---|---|---|
| ollama/ollama | 188,846 | MIT | Tiny local model (1–3B Q4), on-demand only |
| ggml-org/llama.cpp | 137,012 | MIT | The engine under Ollama; alternative server if Ollama misbehaves |
| BerriAI/litellm | 64,336 | MIT core | Model gateway — one endpoint, many providers, fallbacks |
| gethomepage/homepage | 33,916 | GPL-3.0 | The hub's front-door dashboard (~115 MB idle, measured) |
| caddyserver/caddy | 79,856 | Apache-2.0 | Reverse proxy + automatic HTTPS |
| speaches-ai/speaches | 3,795 | MIT | Optional: local Whisper STT for voice jobs (CPU, on-demand; pairs with his Kokoro TTS which stays where it is) |

---

## 4. How this integrates with what Kevin already has (nothing gets replaced)

- **n8n** — already his workflow engine; the hub simply gives his n8n a permanent home on EDGESERVER.
- **Hermes Agent** — already his agent system (267k-star Nous Research project); it moves in as the hub's resident agent service. ODS picking Hermes as *its* default agent too is a good sign both roads lead to the same agent.
- **OmniRoute** — stays as an upstream router. LiteLLM on the hub is the *local* front door; it points at NVIDIA's free tier directly and at OmniRoute/OpenRouter as additional providers, so every hub service configures exactly one endpoint: the hub's.
- **Majordomo / Robot Orchestra / Jarvis** — unchanged; they connect to the hub's LiteLLM endpoint and Qdrant over the LAN/Tailscale instead of each wiring their own providers. The Acer becomes the always-on home they're reachable through.
- **ComfyUI + Kokoro** — stay on the Nitro (GPU work). The hub *calls* them over the network; it doesn't host them.
- **NVIDIA free tier (build.nvidia.com)** — verified in the earlier reel check: OpenAI-compatible, Kimi K3.1 Pro / Nemotron 3 Ultra class models, ~40 RPM, prototyping terms. Perfect hub fuel: the Acer never needs the horsepower because the models live at NVIDIA.

---

## 5. RAM budget — proof it fits in 8 GB

Measured figures are from independent Docker benchmarks (Oct–Dec 2026, cited in research notes); the rest are conservative planning estimates with Docker memory caps set at the budgeted number so nothing can eat the machine.

| Service | Budget (cap) | Basis |
|---|---|---|
| OS (Debian/Ubuntu Server) + Docker daemon | 800 MB | Typical headless baseline |
| Caddy | 60 MB | Estimate |
| Homepage dashboard | 130 MB | 114 MB measured idle |
| Open WebUI (`:slim`) | 400 MB | ~300 MB measured idle |
| LiteLLM gateway | 450 MB | Estimate (Python) |
| n8n | 650 MB | 412 MB idle / 607 MB working, measured |
| PostgreSQL (shared) | 150 MB | Estimate, small instance |
| Qdrant | 300 MB | Estimate at hub scale (Rust) |
| SearXNG + Valkey | 350 MB | Estimate |
| Ollama (idle, no model loaded) | 120 MB | Estimate |
| Hermes Agent service | 450 MB | Estimate (Python) |
| **Steady-state total** | **≈ 3,860 MB (~3.9 GB)** | |
| + Ollama with a 3B Q4 model loaded (transient) | + ~2,200 MB | Model file ~2 GB class |
| **Peak total** | **≈ 6.1 GB** | **Leaves ~1.9 GB headroom** |

Safety valves: per-container memory caps (above), Ollama `keep_alive` short so the model unloads after a few idle minutes, and a 2 GB swap file as insurance against spikes. Disk: ~15 GB of the 1 TB for images + the small model + data.

---

## 6. Runner-up

**n8n Self-hosted AI Starter Kit** (n8n-io, 15,417 stars, Apache-2.0) — official Docker Compose template: n8n + Ollama + Qdrant + PostgreSQL, with a documented CPU-only profile. It's the safest "someone else maintains the wiring" option and lands at ~2.5–3 GB. It loses to the recommended stack because it's a *starter kit*, not a hub: no chat UI, no search, no model gateway, no dashboard, no agent home — and adding those (the natural next step) reproduces the recommended stack anyway, on top of a template you then have to un-trim.

**Alternate UI note:** if Open WebUI's branding-clause licence ever bothers Kevin, the swap is LobeChat — *not* LibreChat, which is blocked by the MongoDB/AVX problem on this specific CPU.

---

## 7. What to avoid (and why)

- **ODS on the Acer** — GPU-first, young project; its local-inference core is wasted here. Revisit for the Nitro.
- **LibreChat on the Acer** — MongoDB 5+ requires AVX; the J5040 has none. It would fail to start, not just run slowly.
- **AnythingLLM / Khoj as the hub** — all-in-one apps that duplicate layers at a higher total footprint.
- **LocalAI / Ollama-with-a-big-model as the "brain"** — a 7B+ model on this CPU eats the whole 8 GB and answers slowly. Inference belongs on the free APIs; local is a 1–3B fallback only.
- **AutoGPT platform, OpenHands, Suna-class agent platforms** — multi-GB sandbox platforms built for machines with real CPUs.
- **Flowise / Langflow** — visual builders duplicating n8n; Flowise's repo is reported archived, Langflow wants ~2 GB+ of Python.
- **AutoGen / AgentGPT** — archived repos; don't build new infrastructure on them.
- **Letta server on day one** — great memory tech, wrong size for now; phase 2 if agent memory outgrows Qdrant + Mem0-library.
- **Weaviate / Milvus** — heavyweight vector infra; Qdrant does the job at a fraction of the RAM.

---

## 8. Install outline (Docker Compose shape — NOT installed)

One `docker-compose.yml` on EDGESERVER, all services on a private Docker network, only Caddy exposed:

```yaml
services:
  caddy:        # reverse proxy, HTTPS, the only public/LAN door
  homepage:     # dashboard linking every service
  open-webui:   # :slim image → points at litellm:4000
  litellm:      # gateway → NVIDIA free tier + OmniRoute/OpenRouter upstreams
  n8n:          # workflows → litellm + qdrant + searxng
  postgres:     # n8n's database
  qdrant:       # vectors / agent memory store
  searxng:      # private search (+ valkey cache)
  ollama:       # tiny local model, on-demand, keep_alive short
  hermes:       # Kevin's Hermes Agent, as a service
# every service: restart: unless-stopped + mem_limit set to the §5 budget
```

Order of work once Kevin approves: (1) Docker + swap on EDGESERVER, (2) Caddy + Homepage skeleton, (3) LiteLLM wired to NVIDIA free tier and smoke-tested, (4) Open WebUI slim, (5) n8n + Postgres + Qdrant, (6) SearXNG, (7) Ollama tiny model, (8) Hermes moved in, (9) point Majordomo/Robot Orchestra at the hub endpoint.

---

## 9. Bottom line for Kevin

- **Best pick:** the composed stack above — Open WebUI (slim) + LiteLLM + n8n + Qdrant + SearXNG + Hermes, behind Caddy + Homepage. ~3.9 GB steady, ~6.1 GB peak, fits with headroom, every part top-of-its-class and actively maintained, and it *hosts what he already runs* instead of replacing it.
- **Runner-up:** n8n's official Self-hosted AI Starter Kit, CPU profile, trimmed.
- **The reel's ODS:** real and respectable (Apache-2.0, ~8k stars) — but it's a GPU machine's stack. Wrong box. It's the Nitro's candidate, not EDGESERVER's.

*Research notes: star counts/licences via GitHub connector + repo LICENSE files, 2026-12-02. RAM measurements: Open WebUI 0.12.3 and n8n 2.44.6 Docker benchmarks (SelfHostMap, Oct 2026) and independent CPU-only VPS measurements (dev.to, Nov 2026); sizemyserver.io idle measurements for Homepage/n8n. One lookup caveat: trychroma/chroma's repo page rendered inconsistent data during this pass, so no star count is quoted for it; its Apache-2.0 licence was confirmed on the repo page.*

---

# PART 2 — Requirements update (Kevin, voice call 2026-12-02, after Part 1)

Full spec: `~/workspace/your_files/acer-ai-server-requirements-2026-12-02.md`. Three additions to the design: **(A) the system is distributed** across Kevin's home-network devices, **(B) the interface is a CLI tool *and* a dashboard styled as multiple live CLI panels**, **(C) nothing forgotten — 12 named sections, each its own panel**, mirroring the Jarvis HUD slice list. The Acer hub is the always-on home for the same map the HUD displays. Part 1's stack stands; this part adds the distribution bus, the hub's own "edge" service, and the pane layer. **Revised totals: ≈ 4.2 GB steady-state, ≈ 6.4 GB peak — still fits 8 GB with ~1.6 GB headroom at peak.**

## 10. (A) Distribution layer — satellites on the home network

**Design: one message bus on the hub; tiny reporters on every other device.**

| Piece | Pick | Verified | Role |
|---|---|---|---|
| Message bus | **NATS** (nats-io/nats-server) | 21,282★, Apache-2.0, active | Single Go binary, ~20–40 MB RAM. Pub/sub + request/reply + JetStream (persistent streams). Every satellite report, agent state change, pipeline event and heartbeat tick rides on it |
| Network fabric | **Tailscale** (already Kevin's) + home LAN | — | Satellites reach the hub by LAN at home and by Tailscale anywhere else; no ports opened to the internet |
| Satellite reporter | Small Python or Go agent (custom, ~50–150 lines) or **Glances** in server mode | Glances: 34,038★, GPL-3.0 | Registers, heartbeats, runs watcher/listener jobs, takes small tasks, reports results |
| Alt. bus | Eclipse Mosquitto (MQTT) | 11,521★, EPL-2.0/EDL | Even lighter (~10–30 MB); NATS wins on request/reply + built-in persistence, MQTT is the fallback if a device only speaks MQTT |
| Alt. monitoring | Netdata | 81,744★, GPL-3.0 | Excellent per-device metrics with parent/child streaming, but ~150–250 MB on the parent and its dashboard isn't CLI-pane styled — used only if Kevin wants deep per-device charts later |

**How satellites work (the protocol):**
1. **Register** — on boot, a satellite publishes `sat.register` {name, device, OS, capabilities: [listener/watcher/worker kinds]}. The hub's edge service records it in the satellite registry (SQLite) — it appears in the System and Connections panes.
2. **Report** — every 15–30 s it publishes `sat.<name>.heartbeat` {cpu, ram, disk, watcher states, last job result}. Watchers also publish events the moment they fire (`sat.<name>.event`).
3. **Work** — the hub (or an agent on it) sends small jobs on `sat.<name>.task` {job, params}; results return on `sat.<name>.result`. Satellites only ever run light work: listeners, watchers, scrapers, file drops, wake/sleep checks — never inference.
4. **Be watched** — the hub's watchdog (part of the edge service) marks a satellite **stale after 3 missed heartbeats** and **down after 5**; both states show in the System/Connections panes and raise a Heartbeat-pane alert. Each satellite has its own NATS credential, issued from the API Vault (the Vault tracks presence/health of the credential, never displays it).

Kevin's own agent-mesh work in his workspace can speak this bus later; the design deliberately uses boring standard plumbing (NATS + JSON) so his mesh, Hermes, Majordomo and Robot Orchestra all plug into the same reporting fabric instead of inventing a second one.

## 11. (B) Interface layer — `edge` CLI + the pane dashboard

No off-the-shelf dashboard can show Skills, Soul, Goals or an API Vault — that data is Kevin's, so this layer is a **thin custom service** (his, small, and the only bespoke piece in the whole design):

- **`edge` service** (one Python/FastAPI or Go process, ~150 MB cap): aggregates every section's state — reads hub service APIs (n8n, Qdrant, Glances, Docker), the state files (skills library, SOUL layer, goals, memory, Brain graph), the connector status checks, and the NATS telemetry — and serves one JSON state API. Everything else is a view of this API.
- **`edge` CLI** — the same API from the terminal: `edge status`, `edge agents`, `edge skills`, `edge mcps`, `edge heartbeat`, `edge goals`, `edge vault` (presence/health only), `edge tail pipelines`, `edge sat list`, etc. Works over SSH/Tailscale from any of Kevin's machines.
- **The dashboard** — one static page (served by Caddy, ~0 extra RAM) laid out as a **grid of 12 live CLI-style panes**: dark monospace panels, each streaming its section over SSE from the edge service — status tables, tail-like event streams, tick marks — so Kevin watches each part working the way you'd watch 12 terminals. Optional extra: a real terminal pane via **ttyd** (12,705★, MIT) embedded in the System panel.
- Homepage (Part 1) stays as the plain link front-door for the *services* (Open WebUI, n8n, Qdrant…); the pane dashboard is the *mission control* for the 12 sections. Different jobs, both cheap.

This is the same relationship as Jarvis: **the HUD is a view; EDGESERVER is where the map actually lives.**

## 12. (C) The 12-section coverage map — nothing forgotten

Every section: its source of truth on the hub, how the edge service collects it, and the gap coverage where a Part-1 component can't surface it natively.

| # | Section | Source of truth on the hub | How it's surfaced | Gap coverage |
|---|---|---|---|---|
| 1 | **System** | Glances API (host CPU/RAM/disk) + Docker API (every container up/down + its RAM vs cap) + NATS satellite telemetry | Pane: host vitals, service table, satellite health; CLI: `edge status` | None — fully covered |
| 2 | **Agents** | Hermes + each agent service publishes state (idle/working/current task/last result) to NATS `agent.<name>.state` | Pane: one row per agent, live state + current job; CLI: `edge agents` | Agents that can't self-report get a **supervisor shim**: a tiny wrapper that launches them and reports state on their behalf — no agent is invisible |
| 3 | **Skills** | Filesystem index of the skills library (his `custom-skills/` + installed skills) + per-agent load config | Pane: full library, which agent has which skill loaded; CLI: `edge skills` | Index rebuilt on file change (watcher), so a skill added anywhere shows up without a restart |
| 4 | **MCPs** | MCP/connector registry on the hub + health probes (the edge service runs each connector's own status check on a timer) | Pane: every MCP server/connector, connected/degraded/down, last check; CLI: `edge mcps` | A connector with no status API gets a TCP/process liveness probe instead — state is "reachable/unreachable", never guessed |
| 5 | **Soul** | SOUL.md / IDENTITY.md / persona files, kept on the hub as the canonical copies | Pane: files present, version, last-modified, hash, which agents run under which persona; CLI: `edge soul` | Pane shows presence/version/hash — full text only on explicit CLI read, so the dashboard never splashes persona content by default |
| 6 | **Heartbeat** | HEARTBEAT.md watch list, executed by hub schedulers (n8n schedules / systemd timers) | Pane: every standing check with a **visible tick** — last run, result, next run; missed ticks flagged; CLI: `edge heartbeat` | The watchdog from §10 rides here too: satellite-down and service-down alerts land in this pane |
| 7 | **Goals** | Kevin's goals records (Goals store/files), read by the edge service | Pane: each goal, status, latest progress entry; CLI: `edge goals` | Progress only changes when a goal record changes — the pane reflects the record, never an inferred status |
| 8 | **Deliverables** | Watched output locations (`your_files/`, goal `files/` dirs) + completion events published on NATS by pipelines/agents | Pane: shipped outputs, newest first, with timestamps and which pipeline/agent produced them; CLI: `edge deliverables` | File-watcher covers tools that never publish events — if a file lands, it appears |
| 9 | **Memory / Brain** | Memory files index + Brain `graph.json` sync state + Qdrant collection stats | Pane: memory file count/freshness, Brain node/edge counts + last sync, vector store size; CLI: `edge brain` | Brain sync already exists as a job — the pane reads its log/state instead of re-implementing it |
| 10 | **Connections** | Connector status checks (same probes as §4, account-level) + Tailscale peer list + satellite registry | Pane: accounts/APIs/devices, state per connection; CLI: `edge connections` | MCPs pane = tool-level, Connections pane = account/device-level; same probe data, two views, no double cost |
| 11 | **Pipelines** | n8n API (workflows active, live executions, last runs) + cron/timer list + loop run-logs | Pane: every running loop with a live execution feed (AgencyLead machine, content runs, sync jobs…); CLI: `edge tail pipelines` | Loops that live outside n8n register as NATS publishers (same shim pattern as agents) so they appear in the same feed |
| 12 | **API Vault** | The hub's credential store (environment/secret files with locked permissions, or the Secure Vault pattern Kevin already uses) | Pane: per key — provider, **present: yes/no**, last health check (a cheap authenticated ping, e.g. provider's models/list endpoint), known expiry (e.g. NVIDIA keys ~6 months); CLI: `edge vault` | **Values are never read by the dashboard, never sent over the API, never logged.** Health = "the ping succeeded", nothing more. A key that can't be pinged cheaply shows presence + last-manual-check date |

## 13. Revised budget & Compose (supersedes §5/§8 numbers)

Added to Part 1: NATS 40 MB · Glances 90 MB · `edge` service 150 MB · dashboard static files ~0 MB.

| | Part 1 | Part 2 (final) |
|---|---|---|
| Steady-state | ≈ 3.9 GB | **≈ 4.2 GB** |
| Peak (tiny model loaded) | ≈ 6.1 GB | **≈ 6.4 GB** |
| Headroom at peak | ~1.9 GB | **~1.6 GB** |

Compose gains three services (`nats`, `glances`, `edge`) on the same private network; satellites are *not* in the Compose — they're the reporter script on each other device, pointed at the hub's NATS over LAN/Tailscale.

**Build order (on Kevin's approval):** Part 1 steps 1–7 → NATS + first satellite reporter on one device as the proof → edge service with System/Agents/Pipelines panes live → remaining nine panes → CLI → Hermes and the existing loops registered. The 12-pane dashboard ships complete, not pane-by-pane over weeks: the edge API is built section-by-section, but Kevin sees it when all 12 are live.
