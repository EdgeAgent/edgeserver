# The `edge` layer — one state API, two views

The only bespoke piece of EDGESERVER. No off-the-shelf dashboard can show
Skills, Soul, Goals or an API Vault — that data is Edge Agency's own — so
this layer is a thin custom service that aggregates the state of everything
on the hub and serves it as **one JSON state API**. The CLI and the
dashboard are two views of that API; neither talks to the underlying
services directly.

```
edge/
├── api/        The state service (FastAPI or Go, ~150 MB cap)
├── cli/        The `edge` command — the API from any terminal
├── dashboard/  One static page: 12 live CLI-style panes over SSE
└── panes/      One module per section — the pane definitions
```

## How it collects

- **Service APIs** — n8n (workflows/executions), Qdrant (collections),
  Glances (host vitals), Docker (container state vs caps)
- **State files** — skills library index, SOUL/IDENTITY layer, goals
  records, memory index, Brain `graph.json` sync state
- **NATS telemetry** — agent state subjects, pipeline events, satellite
  heartbeats (see [../satellite/README.md](../satellite/README.md))
- **Connector probes** — each MCP/connector's own status check on a timer;
  connectors without a status API get a TCP/process liveness probe.
  State is reported as measured — never guessed.

## Build phases

| Phase | What lands |
|---|---|
| 3a | API with **System, Agents, Pipelines** sections live; watchdog for satellites/services |
| 3b | Remaining nine sections; **dashboard ships when all 12 panes are live** |
| 3c | `edge` CLI over the same API (SSH/Tailscale from any of Kevin's machines) |

## Hard rule — the Vault

The API Vault section reports **presence and health only**: per key, the
provider, present yes/no, last health check (a cheap authenticated ping,
e.g. a models/list call) and known expiry. Key **values are never read by
this service, never sent over the API, never logged.** Any code that would
touch a value is out of scope by design.
