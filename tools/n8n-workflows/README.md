# n8n Workflows Library — 4,343 importable workflow templates (hub toolkit)

**What it is:** the largest public collection of ready-to-import
[n8n](https://n8n.io) workflow JSONs — **Zie619/n8n-workflows** on
GitHub. Per its README: **4,343 workflow files, 365 unique
integrations, ~29,445 total nodes, 15 organized categories** (one
folder per app/integration). Every file is a plain n8n workflow JSON:
import it into n8n (file, URL, or paste) and the nodes land on the
canvas. MIT licence. Public since May 2025 — an openly published
community collection gathered from n8n's own site and around the web,
**not** a leak, whatever the reels say.

- Upstream: https://github.com/Zie619/n8n-workflows
- Searchable browser (no install): https://zie619.github.io/n8n-workflows
- Added to EDGESERVER: 2026-12-06, at Kevin's direction (from a
  Crypto Roddy reel he shared; Pip verified the repo the same night).

## How it fits the server

A toolkit library, not a container service — NOT part of
`docker-compose.yml` and no RAM-budget line. n8n is already the hub's
workflow engine; this is its template shelf:

- **Client builds** — lead gen, email outreach, YouTube, AI-agent
  flows: start from a proven shape instead of a blank canvas.
- **Jarvis n8n workflow building** — candidate patterns to adapt when
  Jarvis assembles workflows on request.
- **Learning/reference** — 4,343 real-world examples of how nodes get
  wired, searchable by app, category, complexity, and trigger type.

## Install

```bash
./install.sh        # clones the upstream repo into ./src (git-ignored)
# Or skip the clone entirely and browse/search online:
# https://zie619.github.io/n8n-workflows
```

## Honest notes

- ⚠️ **Import ≠ working.** The JSON lands the nodes on the canvas;
  every workflow still needs YOUR credentials/API keys wired into its
  nodes, and settings checked, before it runs. "Paste it and it works
  instantly" is reel talk.
- ⚠️ **Community-scraped quality varies.** Some files use older node
  versions. Treat every workflow as a starting point: read it
  node-by-node before switching it on.
- ⚠️ **Never import blind near real accounts.** A workflow JSON can
  carry HTTP/webhook nodes pointing anywhere — inspect outbound calls
  before running anything against Kevin's or a client's accounts, per
  the standing check-first rule for third-party code.
- The reel's "leaked / worth hundreds of thousands" framing is
  engagement dressing: the repo is public, MIT-licensed, and free to
  browse without commenting anything to anyone.
