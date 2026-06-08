# Copilot Across the SDLC — A Plan → Implement → Operate Workshop 🚀

**Watch GitHub Copilot evolve from an autocomplete in your editor into an agent that plans features, implements them as a team, and operates them in production.**

This is a hands-on, ~3-hour workshop for engineers who already use in-editor Copilot but have not yet worked with **agentic** workflows. Using a single running example — a small Python (FastAPI) + React TODO app — you'll visit three stations along the software lifecycle and, at the end, watch **two agents pass the baton across the dev/ops boundary**: an Azure SRE Agent diagnoses a live incident and opens an issue, and a Copilot Cloud Agent picks that issue up and opens the fix as a PR.

> **📦 This is a reference repo.** Treat it as a worked example you read, run, and borrow from — not a starting template you have to build inside. You can follow along in **your own repository side by side**: keep this repo open for the specs, Squad config, infra, and scripts, and apply the same patterns to your own codebase as you go.

> **Philosophy: buffet, not menu.** There is deliberately more material here than anyone can finish in the time given. You are not meant to complete everything — you're meant to dive deep into whatever station interests you most and leave with a working reference you can return to.

---

## 🎯 What You'll Learn

- **Plan** — Specify a small feature three different ways (Plan Agent, OpenSpec, SpecKit) and learn to pick the spec approach that fits your team's constraints.
- **Implement** — Operate a pre-built **Squad** of eight specialized agents — with per-task model selection, routing, parallel execution, skills, and cross-session memory — and feel how it differs from a single-agent chat.
- **Operate** — Deploy the app to Azure, onboard an **SRE Agent** with least-privilege access, inject a real incident, and watch an **agent-to-agent incident loop** close end to end.

By the end you'll have a concrete mental model for **where agents add leverage across the whole SDLC**, plus a reference repo, a working spec, working code, a deployed app, and an SRE Agent watching it.

---

## 🧭 The Through-Line

> **Copilot is shifting from autocomplete → agent across the SDLC.**

Each station reinforces a different point on the lifecycle. The two-agent SRE → Cloud handoff at the end is the payoff — the moment the loop visibly closes without a human writing the fix.

```
        PLAN                    IMPLEMENT                   OPERATE
  ┌───────────────┐       ┌──────────────────┐       ┌────────────────────┐
  │  /plan        │       │  8-role Squad     │       │  Deploy to Azure   │
  │  OpenSpec     │  ──▶  │  model-per-task   │  ──▶  │  SRE Agent watches │
  │  SpecKit      │       │  skills + memory  │       │  agent ↔ agent loop│
  └───────────────┘       └──────────────────┘       └────────────────────┘
        spec                  implementation               running system
```

---

## 🗺️ Workshop Structure

The workshop runs ~2h 40m of a 3-hour slot; the rest is buffer, Q&A, and deeper exploration. The middle **Execution block is self-paced** — spend your time where it's most interesting.

| Block | Time | Format |
|---|---|---|
| **Intro:** *Copilot Across the SDLC* | ~25 min | Slides + a live 60–90s teaser of the SRE → Cloud Agent loop |
| **Execution:** Plan / Implement / Operate | ~2 hours | Self-paced labs — pick what to dive into |
| **Recap** | ~15 min | What was learned, what was hard, where to go next |

### The three stations

| Station | What you do | Duration | Start here |
|---|---|---|---|
| **🧩 Plan** | Spec a `priority` field for the TODO app with one of three tools; compare against reference specs for the other two | ~20–30 min | [`labs/01-plan/`](labs/01-plan/README.md) |
| **🛠️ Implement** | Drive a pre-built 8-role Squad to implement a feature; explore routing, model selection, skills, and live memory | ~30–45 min | [`labs/02-implement/`](labs/02-implement/README.md) |
| **🔧 Operate** | Deploy to Azure, onboard the SRE Agent, inject an incident, and watch the agent-to-agent loop close | ~20–45 min | [`labs/03-sre/`](labs/03-sre/README.md) |

Each station uses the **same running example** so the narrative threads together: the feature you *spec* in Plan is the feature the Squad *implements*, and the incident you *operate* is a regression in that same feature.

---

## 🚀 Quick Start

```bash
# 1. Clone the workshop repo
git clone https://github.com/JoranBergfeld/sdlc-workshop.git
cd sdlc-workshop

# 2. Work through the prerequisites (ideally the day before)
cat prerequisites.md

# 3. Validate your environment (Operate station needs Azure)
./scripts/preflight.sh          # macOS / Linux
./scripts/preflight.ps1         # Windows (PowerShell)

# 4. Pick a station and dive in
cat labs/01-plan/README.md     # Plan
cat labs/02-implement/README.md # Implement
cat labs/03-sre/README.md       # Operate
```

> **Start with [`prerequisites.md`](prerequisites.md).** The Plan and Implement stations need only Copilot and the repo. The Operate station additionally needs an Azure subscription and a few day-before setup steps — don't leave those to the morning of.

---

## 🏗️ The Running Example

A small **TODO app** kept deliberately simple so the focus stays on the agents, not the application:

- **Backend** — Python / **FastAPI**. Pydantic-typed models reinforce the spec-driven theme, and the auto-generated OpenAPI doc is a natural artifact to point at during specs and reviews.
- **Frontend** — **React**, deployable to Azure Static Web Apps.
- **Persistence** — an intentional **in-memory store**, seeded at startup. No external database or migration tooling. This keeps the focus off data infrastructure; the accepted trade-off is that app data resets on every redeploy. The priority-field "migration" is therefore a lightweight in-code transform over seeded items, not a database schema migration.

The app surfaces its **build SHA** through telemetry and a `/version` endpoint, so in the Operate station the SRE Agent can ground its diagnosis in the actually-running build rather than guessing.

---

## 📁 Repository Layout

```
sdlc-workshop/
├── README.md                     # You are here
├── prerequisites.md              # Tools, accounts, and day-before setup
├── docs/
│   └── plan.md                   # Full workshop design (facilitator reference)
├── labs/
│   ├── 01-plan/                  # 🧩 Plan station — spec the priority feature
│   ├── 02-implement/             # 🛠️ Implement station — drive the Squad
│   └── 03-sre/                   # 🔧 Operate station — SRE + Cloud Agent loop
├── specs/                        # Reference specs (one per planning tool)
│   ├── plan-agent.md
│   ├── openspec/
│   └── speckit/
├── app/
│   ├── backend/                  # FastAPI TODO API
│   └── frontend/                 # React app (Static Web Apps deployable)
├── .squad/                       # Committed, pre-built 8-role Squad
├── infra/
│   └── main.bicep                # ACR, ACA, SWA, Log Analytics, App Insights, 5xx alert
└── scripts/                      # .sh (macOS/Linux) + .ps1 (Windows) variants
    ├── preflight.sh / .ps1       # Day-before validation
    ├── deploy.sh / .ps1          # One-command deploy
    ├── reset.sh / .ps1           # Re-arm the incident / reset app state
    └── destroy.sh / .ps1         # Teardown
```

---

## ✅ Before You Begin

- [ ] You're comfortable with in-editor GitHub Copilot (this workshop goes beyond it).
- [ ] You've read [`prerequisites.md`](prerequisites.md) and installed the tools for the station(s) you'll attempt.
- [ ] For the Operate station: you have an Azure subscription with rights to create resources, and you've run `./scripts/preflight.sh` (macOS/Linux) or `./scripts/preflight.ps1` (Windows) successfully.
- [ ] You accept the **buffet** premise — you will not finish everything, and that's the point.

---

## 📚 Where to Go Further

- **Plan** — build a custom planning skill; explore OpenSpec change history in PRs; adopt SpecKit constitution patterns for larger features.
- **Implement** — build a skill library for your team; vary model assignments against a cost target; experiment with role specialization.
- **Operate** — extend the SRE → Cloud loop to other Azure services; add Teams/Slack alert routing; run a security review of the agent's scopes.

---

**Ready?** Read [`prerequisites.md`](prerequisites.md), then pick a station: [Plan](labs/01-plan/README.md) · [Implement](labs/02-implement/README.md) · [Operate](labs/03-sre/README.md).
