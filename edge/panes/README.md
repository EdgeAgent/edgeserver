# Panes — one module per section

Each of the twelve sections gets one pane module here, defining: the
section's schema, its collector (in `../api/`), and how the pane renders
it (table, tail feed, or tick list). The coverage map below is the
contract — source of truth and gap coverage per section, from the
research (§12).

| # | Pane | Source of truth | Renders as | Gap coverage |
|---|---|---|---|---|
| 1 | System | Glances API + Docker API + satellite telemetry | Vitals + service table | — |
| 2 | Agents | NATS `agent.<name>.state` | Live rows: state, current job | Supervisor shim reports for agents that can't self-report |
| 3 | Skills | Skills-library filesystem index + per-agent load config | Library table | File-watcher rebuilds the index live |
| 4 | MCPs | Connector registry + per-connector status checks | State list, last check | Liveness probe where no status API exists |
| 5 | Soul | SOUL.md / IDENTITY.md on the hub | Presence, version, hash | Full text only via CLI, never splashed on the page |
| 6 | Heartbeat | HEARTBEAT.md checks on hub schedulers | Tick list: last run, result, next run | Watchdog alerts (satellite/service down) land here |
| 7 | Goals | Goals records, read-only | Status + latest progress | Reflects the record; never infers |
| 8 | Deliverables | Watched output dirs + NATS completion events | Newest-first feed | File-watcher catches tools that never publish |
| 9 | Memory/Brain | Memory index + Brain sync state + Qdrant stats | Counts + freshness | Reads brain-sync's state; doesn't re-implement it |
| 10 | Connections | Connector probes (account level) + Tailscale peers + satellite registry | State list | Same probe data as MCPs, second view, no double cost |
| 11 | Pipelines | n8n API + timers + run logs | Live execution feed | Off-n8n loops publish to NATS via the shim pattern |
| 12 | API Vault | Hub credential store | Presence + health + expiry | Values never read, sent, or logged — by design |
