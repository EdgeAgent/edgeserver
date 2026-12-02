# The dashboard — 12 live CLI panes

**Phase 3b.** One static page (served by Caddy from this directory, ~0
extra RAM) laid out as a **grid of twelve dark monospace panes**, one per
section. Each pane streams from the edge API over SSE: status tables,
tail-like event feeds, visible heartbeat ticks — watching the hub work
the way you'd watch twelve terminals.

- Panes are defined in `../panes/` — one module per section.
- Optional extra: a real terminal pane via **ttyd** embedded in the
  System panel.
- Homepage (the services front door) is a different page for a different
  job; this dashboard is mission control for the twelve sections.
- The dashboard ships **complete**: Kevin sees it when all 12 panes are
  live, not pane-by-pane over weeks. The API is built section-by-section
  underneath; the reveal is once.
