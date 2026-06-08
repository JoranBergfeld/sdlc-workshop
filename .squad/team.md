# Squad Team

> SDLC workshop — Implement section. A deliberately expanded eight-role team so the
> full software lifecycle (design, build, test, ship, review, secure) is visible.
> A fresh `squad init` normally proposes a smaller 3–7 member cast; this team is
> curated for teaching.

## Coordinator

| Name | Role | Notes |
|------|------|-------|
| Squad | Coordinator | Routes work, runs ceremonies, enforces handoffs and the Reviewer gate. |

## Members

| Name | Role | Charter | Status |
|------|------|---------|--------|
| luke | Frontend Engineer | agents/luke/charter.md | active |
| vader | Backend Engineer | agents/vader/charter.md | active |
| threepio | Docs Writer | agents/threepio/charter.md | active |
| chewie | Test Engineer | agents/chewie/charter.md | active |
| r2d2 | DevOps Engineer | agents/r2d2/charter.md | active |
| mace | Reviewer | agents/mace/charter.md | active |
| yoda | Architect | agents/yoda/charter.md | active |
| boba | Security Reviewer | agents/boba/charter.md | active |

## System agents

| Name | Role | Notes |
|------|------|-------|
| scribe | Scribe | Merges decisions and history in the background. Never needs routing. |
| ralph | Ralph | Persistent-memory loop agent. Maintains context across sessions. |

## Model tiers

Per-agent models are pinned in `.squad/config.json` (`agentModelOverrides`) and
mirrored in each charter's `## Model` section.

| Tier | Model | Agents |
|------|-------|--------|
| cheap | `MAI-Code-1-Flash` | threepio, chewie |
| medium | `gpt-5.3-codex` | luke, r2d2, mace |
| high | `claude-opus-4.6` | vader, yoda, boba |

> `MAI-Code-1-Flash` is Microsoft's low-cost model in GitHub Copilot. It is not in
> Squad's built-in catalog, so if it is unavailable on your plan the coordinator
> falls back to a fast-tier model such as `claude-haiku-4.5`.

## Project Context

- **Project:** SDLC workshop reference repo (FastAPI backend + React frontend)
- **Section:** Implement (Plan → Implement → Operate)
