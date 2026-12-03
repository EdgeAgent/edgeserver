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
## 2026-12-02 — Big smoke test + 300 panel on the hardened tree (Kevin's order)

- **State tested:** `b1f06f8` + hardening commits `4ea692b` (healthchecks,
  log rotation, service_healthy ordering on all 15 services) and `d6a0a17`
  (backup/restore/update/verify scripts, systemd boot service, install.sh
  finishing steps), on this `hardening` branch — unmerged, unpushed.
- **Hypothesis:** the hardened build is statically sound and panel-clean
  enough that the only remaining gate is the live install on the Acer.
- **Smoke test (static suite, 138 checks):** 137 PASS / 1 FAIL. The one
  failure is environmental — shellcheck is not installed in the build VM;
  all 6 shell scripts pass `bash -n`. Verified highlights: caps sum
  5,924 MB of 8,192 MB; only Caddy publishes ports; kimi-uncensored in
  zero of 10 fallback chains; every Compose/gateway env var documented in
  `.env.example`. The repo's own `verify.sh` static half: PASS. **No live
  stack-up was run or claimed** — no Docker in the VM, nothing on the Acer
  yet; the live half runs at install time.
- **Panel (Panel in a Box, builders mix, 300, seed 42, 7 runs):** full
  repo **7.2 / trust 6.9 / 31% would act**. Areas: architecture 6.6,
  completeness 6.3 ⚠️, install 6.9, reliability 6.3 ⚠️, security 6.7,
  maintainability 6.3 ⚠️ (below the 6.5 gate). Top objection on five of
  six areas: "a promise with nothing to touch" (~197/300) — nothing has
  ever run, so runtime-dependent scores are capped exactly as the
  pipeline's were by $0 closed.
- **Top fixes (record):** (1) install on the Acer and run the live drills,
  print measured numbers; (2) close the start-to-finish gaps — whole-stack
  default install, installer warnings for the OmniRoute image + tailnet
  hostname, build or re-scope the `edge`/dashboard layer; (3) scheduled +
  off-box backups, one tested restore, pin the 9 floating image tags.
- **Result:** full record at
  `~/workspace/your_files/edgeserver-smoke-and-panel-2026-12-02.md`
  (smoke table + panel scores + fixes + the not-live-tested boundary).
- **Keep.** Next: merge `hardening` → main and push (parent's call), then
  the Acer install session, where the live half of this test runs.

## 2026-12-02 — Four structural gaps closed (Kevin's order, post 300-panel re-run)

- **Hypothesis:** the panel's flat safety/correctness scores were four
  documented controls missing from the config, not design flaws — one
  auth/render pass in install.sh + compose closes all four.
- **Built:** (1) `LITELLM_MASTER_KEY` now passes into the litellm
  container from .env, and open-webui/hermes present it as their gateway
  key in place of the "hub-internal" placeholder. (2) install.sh renders
  `config/searxng-settings.yml` from the example with the generated
  SEARXNG_SECRET substituted; compose mounts the rendered file, never
  the template. (3) install.sh renders `config/Caddyfile.rendered` with
  the front-door host (FRONT_DOOR_HOST from .env, default the LAN
  address its closing message prints); compose mounts the rendered file.
  (4) NATS runs from a rendered server config
  (`config/nats.conf.example` → host-local `config/nats.conf.rendered`)
  carrying JetStream, the monitor port, and an authorization block: the
  hub credential (generated into .env at install) plus one user line per
  satellite at issuance; edge/hermes NATS_URLs carry the hub credential.
  verify.sh now also fails if a rendered config still carries its
  template placeholder, and checks NATS_HUB_PASSWORD is set. Rendered
  files are git-ignored.
- **Result:** verify.sh PASS (static half; live half still awaits the
  Acer — nothing booted, same boundary as the panel). Dry render with
  dummy values proved the rendered path carries no placeholder and the
  substitutions land. Static only — the live proof is the Acer install.
- **Keep.** Next: Acer install session (live half), then a panel re-run
  against a stack that has actually run.
