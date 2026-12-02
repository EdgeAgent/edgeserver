# edge API — the hub state service

**Phase 3.** One small service (Python/FastAPI or Go; 150 MB budget cap)
that aggregates every section's state and serves it to the CLI and the
dashboard.

## Shape

- `GET /api/state` — the full state snapshot, one object per section
- `GET /api/state/{section}` — one section (system, agents, skills, mcps,
  soul, heartbeat, goals, deliverables, brain, connections, pipelines, vault)
- `GET /api/stream` — SSE stream of section updates and event feeds
  (the dashboard's panes subscribe here)
- `GET /api/health` — the service's own health

## Collectors (one per section)

Each section has a collector with a single job: read its source of truth
(see the coverage map in the root README) and normalise it into the
section's schema. Collectors run on their own cadences — telemetry-driven
sections (System, Agents, Pipelines) update on NATS events; file-driven
sections (Skills, Soul, Deliverables) update on file-watcher events;
probe-driven sections (MCPs, Connections, Vault) update on a timer.

## Watchdog

Part of this service: satellites go **stale after 3 missed heartbeats,
down after 5**; hub services are watched the same way via the Docker API.
Alerts are published to NATS and surface in the Heartbeat pane.

## Not yet built

This directory is the design contract for phase 3 — the service, its
Dockerfile and the collectors are written in that phase, against the
schemas the panes in `../panes/` define. No stub code lives here on
purpose: an honest spec beats fake scaffolding.
