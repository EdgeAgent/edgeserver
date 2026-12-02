# `edge` CLI — the hub from any terminal

**Phase 3c.** A thin client over the edge API (see `../api/`), usable over
SSH/Tailscale from any of Kevin's machines. If a section exists in the
dashboard, it exists here.

```
edge status          System pane: host vitals, service table, satellite health
edge agents          Every agent: state, current job, last result
edge skills          Skills library + which agent has what loaded
edge mcps            MCP servers / connectors: connected, degraded, down
edge soul            Persona files: presence, version, hash (full text only on `edge soul show`)
edge heartbeat       Standing checks: last tick, result, next run
edge goals           Goals and their latest recorded progress
edge deliverables    Shipped outputs, newest first
edge brain           Memory index + Brain graph sync state + Qdrant stats
edge connections     Accounts, APIs, Tailscale peers, satellite registry
edge pipelines       Running loops; `edge tail pipelines` streams live executions
edge vault           Keys: presence + health only — values are never printable
edge sat list        Satellites: registered, last heartbeat, state
```

Output is plain tables and tails, scriptable, no colour dependency —
designed to read well in the same terminal style as the dashboard panes.
