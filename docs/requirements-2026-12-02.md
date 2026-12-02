# Acer AI Server — Requirements (Kevin, voice call 2026-12-02)

**Machine:** EDGESERVER — Acer Aspire XC-830, Pentium Silver J5040, 8 GB RAM, 1 TB storage, integrated graphics, no GPU.

**Concept:** A real AI server — the home base where ALL of Kevin's agents live. Lightweight enough for the Acer. NOT a local big-model box: the Acer is the hub/orchestrator; heavy inference routes out to free cloud APIs (NVIDIA build.nvidia.com free tier, OpenRouter free via OmniRoute). Tiny local models only for light/offline jobs.

**Distribution:** Spread across the devices on Kevin's home network — Acer stays the brain; lighter satellite pieces (listeners, watchers, small workers) can run on other network devices and report back to the hub.

**Interface:** BOTH a CLI tool and a dashboard — the dashboard is built like multiple CLI panels: separate live sections/panes so Kevin can watch each part working. One pane per section below.

**NOTHING FORGOTTEN — every section must exist (Kevin's words: "skills, MCPs, everything… the soul… heartbeat… goals… deliverables"):**
1. **System** — host health, services up/down, resource use
2. **Agents** — every agent, its state, what it's doing right now
3. **Skills** — the full skills library, loaded/available per agent
4. **MCPs** — every MCP server/connector, connection state
5. **Soul** — persona/identity files (SOUL.md layer)
6. **Heartbeat** — the standing checks/watch list, ticking visibly
7. **Goals** — Kevin's goals and progress
8. **Deliverables** — outputs produced, files shipped
9. **Memory / Brain** — memory files + the Brain graph state
10. **Connections** — accounts, APIs, devices on the network
11. **Pipelines** — running loops/workflows (AgencyLead machine, content runs, etc.)
12. **API Vault** — keys/credentials status (never values — presence and health only)

**Status:** GitHub research sweep running (ranked stack + RAM budget → acer-ai-server-stack-research-2026-12-02.md). Nothing installed on EDGESERVER until Kevin approves the design.

## Amendment — 2026-12-02 (~09:52 EST, Kevin)

Model policy changed from the original concept above: **ALL models, including the free ones.** The gateway is not a free-tier-only design — frontier paid providers (Anthropic, OpenAI, Google, Amazon Ergo on Bedrock) and OpenRouter's full catalogue are first-class entries alongside the NVIDIA free tier and the tiny local model. Free endpoints are one lane, not the ceiling. `config/litellm_config.yaml` and the README carry the amended design.
