# Hermes Agent — the resident agent service

**Phase 4.** Hermes Agent (NousResearch/hermes-agent) is already Edge
Agency's agent system. EDGESERVER doesn't replace it — it gives it a
permanent home as one capped service on the hub (450 MB budget).

## How it gets packaged

This directory will hold a thin `Dockerfile` that packages the existing
Hermes checkout at install time (the checkout itself is not vendored into
this repo). Inside the hub, Hermes is configured like every other
service:

- **Models** — points at the LiteLLM gateway (`http://litellm:4000/v1`),
  one endpoint, no provider keys of its own
- **State** — publishes to NATS on `agent.hermes.state`, so the Agents
  pane shows it live like every other agent
- **Memory** — reads/writes the hub's Qdrant alongside its own stores

## Why it fits

The one-command bundle evaluated in the research (Osmantic/ODS) also
chose Hermes as its default agent — two independent roads to the same
resident agent is a good sign. Hermes was rejected as the *hub itself*
only in the sense that a hub is plumbing (proxy, gateway, bus, panes);
Hermes is the first citizen that lives in it.
