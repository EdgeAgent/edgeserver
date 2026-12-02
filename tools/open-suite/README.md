# Open Suite — web security testing tool (hub toolkit)

**What it is:** a free, open-source alternative to Burp Suite — an intercepting
proxy and web-app security testing suite (Proxy, Repeater, Intruder,
Collaborator) with a crawler and vulnerability scanner built on the proven
**OWASP ZAP** engine. AGPL-3.0, no licence gates, deliberately no AI features
(it never sends target traffic to a third-party model).

- Upstream: https://github.com/scottsturrock/open-suite
- Added to EDGESERVER: 2026-12-02, at Kevin's direction.

## How it fits the server

Open Suite is a **desktop GUI application**, not a container service — it is
NOT part of `docker-compose.yml` and has no RAM-budget line. It lives in the
hub toolkit and runs:

- on the hub itself when a display session is in use, or
- on any satellite/workstation on the network (it's a single self-contained
  Linux AppImage — download, `chmod +x`, run).

Its job in the stack: the manual web-testing lane — intercepting, replaying
and tampering with live app traffic, and ZAP-driven crawl/audit scans — for
work the agent runtimes don't do (e.g. web-app targets on bug-bounty
programs). WordPress code-audit work (Patchstack/Wordfence lane) stays with
the existing audit flow; this is the live-traffic tool.

## Install

```bash
./install.sh        # downloads the latest AppImage into ./bin/
./bin/opensuite-x86_64.appimage
```

## Honest notes

- Young project (repo created 2026-10-19; ~1,245 stars, actively released).
  Detection credibility comes from the ZAP engine underneath it.
- A few extension features are still unfinished upstream (see their
  ROADMAP.md). The core proxy/scanner toolset is built.
- Only ever point it at targets you're authorized to test — written program
  scope or your own systems. The house bug-bounty rules apply unchanged.
