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

## 2026-12-02 — Big smoke test + 300 panel (Kevin's order)

- **Hypothesis:** the merged build (hardening + ops layer + one-command
  install) is start-to-finish sound as static configuration.
- **Smoke test (static suite; no Docker on this machine, nothing on the
  Acer yet):** 23 checks — 16 PASS, 7 FAIL. Full record:
  ~/workspace/your_files/edgeserver-smoke-test-panel-2026-12-02.md.
- **Fixed same day (commit b8cae1c):** OPENUNCENSORED_API_KEY now reaches
  the litellm container; install.sh --phase N / --phase=N forms work as
  documented (regression-tested, 7 cases); install closing message no
  longer prints an unpublished gateway port.
- **Open (structural, reported not patched):** gateway master key never
  delivered to the gateway container (auth story incoherent across
  litellm/open-webui/hermes); SearXNG mounts the example settings with
  the placeholder secret unsubstituted; Caddyfile placeholder hostname
  vs the installer's printed front-door URL; NATS runs without the
  documented per-satellite auth.
- **300 panel (investors, seed 42):** full build 6.7/6.4 · completeness
  6.2/5.9 · correctness 6.6/6.2 · safety 6.3/6.0 · install 6.2/5.9.
- **Keep** the build; the three structural fixes are the pre-install list.
