# Satellites — the network spread

Every device on Kevin's home network can run a tiny **reporter** that
plugs it into the hub: it registers, heartbeats, takes small jobs, and
reports back over **NATS** on the LAN or via Tailscale. No ports are
opened to the internet; satellites only ever make outbound connections
to the hub.

The reporter is a small Python or Go agent (~50–150 lines), or **Glances**
in server mode for pure telemetry devices. Satellites run **light work
only** — listeners, watchers, scrapers, file drops, wake/sleep checks —
never inference.

## The protocol (NATS subjects, JSON payloads)

| Step | Subject | Payload |
|---|---|---|
| Register (on boot) | `sat.register` | `{name, device, os, capabilities: [listener/watcher/worker kinds]}` |
| Heartbeat (every 15–30 s) | `sat.<name>.heartbeat` | `{cpu, ram, disk, watcher_states, last_job_result}` |
| Event (the moment it fires) | `sat.<name>.event` | `{kind, detail, at}` |
| Job (hub → satellite) | `sat.<name>.task` | `{job, params}` |
| Result (satellite → hub) | `sat.<name>.result` | `{job, ok, detail, at}` |

Agents and pipelines ride the same bus: `agent.<name>.state`,
pipeline execution events, and the edge service's watchdog alerts.

## Registry & watchdog

- On `sat.register`, the edge service records the satellite in its
  registry (SQLite) — it appears in the System and Connections panes.
- The watchdog marks a satellite **stale after 3 missed heartbeats** and
  **down after 5**; both states raise a Heartbeat-pane alert.
- Each satellite authenticates with **its own NATS credential**, issued
  by the hub. The API Vault tracks each credential's presence and health
  — never its value. The hub enforces this: the NATS server runs with
  an authorization block (rendered at install from
  `config/nats.conf.example` into the host-local
  `config/nats.conf.rendered`) holding the hub credential plus one user
  line per satellite, added to the template at issuance.

## Fallbacks noted in the research

- **Mosquitto (MQTT)** if a device only speaks MQTT — lighter still,
  but NATS wins on request/reply + JetStream persistence.
- **Netdata** only if deep per-device charts are ever wanted; its
  dashboard isn't CLI-pane styled, so it is not the primary.
