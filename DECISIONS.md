# DECISIONS.md

## 2026-06-02 — Align security with per-project sandbox

**Decision:** Applied three changes from `sandbox/` to `shared-sandbox/`:

1. **Claude cache wipe** in `entrypoint.sh` — removes cached conversations so a new agent doesn't find traces of prior sessions (container-escape discussions, security config).

2. **`home_dev` named volume** in `docker-compose.yml` — makes `/home/dev` writable despite `read_only: true`, required for Claude Code to persist settings and for the cache wipe to function.

3. **`ANTHROPIC_API_KEY` env var** in `docker-compose.yml` — maps secret from `.env` so Claude CLI inside the container can authenticate.

4. **Removed invalid `pid: "service"`** from `docker-compose.yml` — not a valid Docker Compose option (same fix as `dfb03c0` in sandbox).

**Why:** Threat model is identical — hallucinating LLM agent must not find escape context or function without the API key. Shared environment had drifted from the hardened baseline.

**Trade-off:** Adding `home_dev` volume increases the writable surface — Claude Code settings are now persisted across restarts. Acceptable because settings don't contain escape instructions and losing them would break agent UX (re-onboarding on every restart).
