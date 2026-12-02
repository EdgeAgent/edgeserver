# Build log

Lineage: hypothesis → what was built → metric/result → keep/discard → next.

## 2026-12-02 — Repository created (design phase)

- **Hypothesis:** a composed stack of mature upstream projects (Open WebUI
  slim + LiteLLM + n8n + Qdrant + SearXNG + Hermes, NATS bus, custom
  `edge` layer) fits the Acer XC-830's 8 GB where every all-in-one bundle
  is GPU-first dead weight. Research verdict in
  `docs/stack-research-2026-12-02.md`.
- **Built:** this repo — README with architecture/stack/budget/coverage
  map, finished branding (banner + icon, Ink Navy/gold, SDR-banner
  family), proprietary licence, phase-gated `docker-compose.yml` with
  every service capped at its budget number, config examples
  (LiteLLM/Caddy/Homepage/SearXNG, placeholders only), and honest
  phase-noted scaffolding for `edge/`, `satellite/`, `hermes/`, `deploy/`.
  No fabricated working code; no credentials anywhere.
- **Banner:** v1 (condensed wordmark, busy pane motif) judged against the
  SDR Team in a Box banner and replaced — v2 uses the house pattern
  (two-line white/gold wordmark, sentence-case subtitle, one minimal
  hub-ring motif). Icon regenerated as a hub glyph and colour-matched to
  brand (#0E1A2B / #C9A84C) programmatically.
- **Result:** local repo committed; design/research phase complete.
- **Keep.** Next: Kevin creates the empty `edgeserver` repo on GitHub →
  push. Then install phase 1 on his approval.
