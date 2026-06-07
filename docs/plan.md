# SDLC Workshop — Implementation Plan

## Problem statement

Design a ~3-hour in-person workshop that walks engineers (already familiar with in-editor GitHub Copilot) through three high-leverage agentic patterns along the SDLC: **Plan → Implement → Operate.** Philosophy is *buffet, not menu*: provide more material than can be consumed; the goal is to inspire deep-dives, not force completion. Each section has self-paced labs and a polished reference repo so participants can chase whichever section interests them most.

## Approach

Three connected stations along the SDLC, each anchored by the same running example (a Python+React TODO app):

1. **Plan** — Specify a small feature with one of three tools: Plan Agent (`/plan` in Copilot CLI / VS Code), OpenSpec, or SpecKit. Reference specs for all three are provided so participants can compare without doing all three themselves.
2. **Implement** — Use a pre-built **Squad** of 8 roles (FE, BE, Docs, Tests, DevOps, Reviewer, Architect, Security) with model-per-task assignments. Explore 5 pre-built skills and the memory-across-sessions deep-dive.
3. **Operate** — Deploy backend to Azure Container Apps, frontend to Static Web App. Onboard Azure SRE Agent with read access to Log Analytics + the repo. Inject a deliberate API regression; watch the end-to-end loop close: **alert → SRE Agent diagnoses (logs + recent commits) → GitHub Issue → Copilot Cloud Agent PR → human review → merge → CD redeploy → alert clears.**

Two agents pass the baton across the dev/ops boundary — that's the workshop's punchline.

## Audience & format

- **Audience:** engineers experienced with in-editor Copilot but new to agentic workflows (CLI `/plan`, Squad, SRE Agent, Cloud Agent).
- **Delivery:** primarily in-person; materials must also work async (solo or small-team).
- **Stack chosen for the running example:** React (frontend) + Python/**FastAPI** (backend). FastAPI default because Pydantic-typed models reinforce the spec-driven theme and auto-generated OpenAPI is a natural artifact to point at during specs/reviews.
- **Persistence:** intentionally an **in-memory store** (seeded at startup) — no external DB or migration tooling. Keeps the focus off data infrastructure; the accepted trade-off is that app data resets on every redeploy. The priority-field "migration" is therefore a lightweight in-code transform over seeded items, not a DB schema migration.

## Overall structure

| Block | Approx. time | Format |
|---|---|---|
| Intro: *Copilot Across the SDLC* | ~25 min | Slides + live teaser of the SRE→Cloud Agent loop |
| Execution (Plan / Implement / Operate, self-paced) | ~2 hours | Self-paced labs; participants pick what to dive into |
| Recap | ~15 min | What was learned, what was hard, where to go further |

Total ~2h 40m; remainder is buffer / Q&A / deeper exploration. Time-per-section inside the Execution block is intentionally unfixed.

## Through-line

> **Copilot is shifting from autocomplete → agent across the SDLC.**

Each section reinforces a different point on the lifecycle. The two-agent SRE→Cloud handoff at the end demonstrates the loop closing.

---

## Intro section (~25 min, live)

Slide deck lives in a **separate repo / Deckio project**, not the workshop reference repo.

Slide flow:
1. Where we are today — Copilot as inline pair-programmer (audience's baseline)
2. What's changing — agents that plan, implement multi-step work, and operate live systems
3. The three SDLC stations we'll visit — Plan / Implement / Operate
4. The buffet promise — "you won't finish; you'll leave with a reference repo + working spec + working code + a deployed app + an SRE Agent watching it"
5. Prerequisites + repo bootstrap — one slide with the clone/setup command
6. **Live teaser (~60–90s):** show the SRE→Cloud Agent loop closing on the demo app. Alert fires → Issue appears → PR opens → merged → alert clears. This is the "wait, what?!" moment that earns the next 2 hours of attention.

---

## Plan section (in Execution block)

**Learning objectives:** by the end you can (a) describe the three spec approaches and the trade-offs between them, (b) produce a usable spec for a small feature, and (c) pick a planning approach that fits your team's constraints.

**Premise:** participants pick **one** of three spec approaches and use it to spec the target feature. Reference specs already authored with the other two tools are provided for comparison.

**Target feature for the lab:** *Add a 'priority' field to TODO items, sortable in the UI, with a default applied to existing (seeded) items.* Small enough to spec in ~20 min; meaty enough to surface FE/BE/data-shape concerns and let the three tools differentiate.

### Per-tool subsection structure (each gets its own guide)

Every tool subsection includes three parts:

- **Description** — what the tool is, who builds it, what artifact it produces
- **How to use it** — concrete workflow for this feature, with the exact commands / file structures
- **When to consider it** — decision guidance (install constraints, team style, artifact persistence, workflow shape)

### The three tools

1. **Plan Agent (`/plan` in Copilot CLI and the Plan Agent in VS Code)**
   - **Description:** Conversational planning capability built into Copilot; same paradigm, two surfaces. Produces chat-style output / markdown.
   - **How to use:** in CLI run `copilot` and use `/plan`; in VS Code use the Plan Agent. Walk through prompting for goals, constraints, acceptance criteria; save output to `spec.md`.
   - **When to consider:** zero install required; constrained environments where extra packages are blocked; rapid drafting; works wherever Copilot does.

2. **OpenSpec**
   - **Description:** Lightweight structured spec system. Proposals live in `openspec/changes/<change-id>/`; each contains `proposal.md`, `tasks.md`, `design.md`, `specs/`. Version-controllable, simple format.
   - **How to use:** `openspec change add priority-field`, edit the proposal, add tasks, define specs. Show how Copilot CLI / VS Code can author each file.
   - **When to consider:** lightweight structure preferred over a heavier framework; want version-controlled spec history; comfortable with markdown-as-source-of-truth.

3. **SpecKit**
   - **Description:** Microsoft's opinionated spec-driven dev tool. Multi-phase workflow: constitution → spec → plan → tasks → research. Produces a structured project.
   - **How to use:** initialize a SpecKit project; walk through `/constitution`, `/specify`, `/plan`, `/tasks`. Show the produced artifacts and how they chain.
   - **When to consider:** want a comprehensive opinionated workflow with explicit phase gates; building larger features that benefit from constitution-style guardrails; teams adopting spec-driven development as a practice.

### Materials provided for Plan section

- 1-page comparison/decision aid (links into the three subsections)
- Three reference specs for the priority-field feature, one per tool, in `specs/`
- Lab handout per tool (`labs/01-plan/<tool>.md`)

### Stretch
- Try a second tool on the same feature; compare deltas
- Spec a more ambitious feature (e.g., "shareable lists") with the tool of your choice

---

## Implement section (in Execution block)

**Learning objectives:** by the end you can (a) configure and operate a multi-role Squad, (b) apply per-task model selection against a cost/capability budget, (c) use Squad skills to automate recurring SDLC chores, and (d) see cross-session memory influence new work.

**Premise:** participants use a **pre-built Squad** with 8 roles to implement a feature against the reference repo.

### Squad roles (8) + model-per-task lesson

Three tiers demonstrate cost-vs-capability: **MAI-Code-1-Flash** (Microsoft's in-house coding model, cheapest — announced June 2026), **Codex** (medium), **Claude Opus** (high).

| Role | Default model | Why |
|---|---|---|
| Frontend | Codex (medium) | Solid React reasoning at medium cost |
| Backend | Opus (high) | FastAPI / data logic benefits from the strongest model |
| Docs | MAI-Code-1-Flash (cheap) | Fast and very cheap; sufficient for prose |
| Tests | MAI-Code-1-Flash (scaffolding) + Codex (tricky cases) | Demonstrates per-task model selection |
| DevOps | Codex (medium) | Bicep / GH Actions / scripts |
| Reviewer | Codex (medium) | Cross-cutting feedback |
| Architect | Opus (high) | Highest-leverage decisions |
| Security | Opus (high) | High-stakes |

Concrete cost/quality lesson baked into the config: cheapest model for repetitive scaffolding/prose, medium for general dev, strongest for tricky/high-stakes work. Validate the Squad setup with `squad doctor` (part of the pre-flight check) before starting.

### Five pre-built skills (all self-contained, no external systems)

1. **Squad standup** — every role reports last task / next task / blockers. Showcases multi-agent coordination + memory-across-sessions. *Uniquely Squad — single-agent Copilot literally cannot do this.*
2. **Spec-to-tasks breakdown** — reads the spec produced in the Plan section, emits a task checklist file. Creates a narrative thread Plan → Implement.
3. **Generate ADR** — writes `docs/adrs/NNN-title.md` from a decision prompt.
4. **Doc freshness audit** — Docs role cross-checks `README.md` and `docs/` against the current code; flags stale references.
5. **Codebase onboarding tour** — Architect explains structure, Backend explains key endpoints, Frontend explains components.

Skills 1 and 2 get walked through live; 3–5 are reference material participants can explore.

### Memory deep-dive walkthrough

- "Watch memory grow" exercise: do a first task, inspect the memory store, do a related second task, observe continuity. Memory is built **live during the session** — no pre-seeded memories to set up or distribute.

### Lab task menu

Pick one (or more):
- Implement the priority-field feature you specced
- Add a "bulk delete" feature
- Fix a deliberately-introduced bug branch

Each maps to different roles activating prominently.

### Stretch
- Modify the squad (add/remove a role, swap model assignments, observe difference)
- Write a 6th custom skill

---

## SRE / Operate section (in Execution block)

**Learning objectives:** by the end you can (a) deploy a containerized app to Azure (ACA + SWA), (b) onboard an SRE Agent with least-privilege scopes, and (c) observe a closed agent-to-agent incident loop: SRE Agent → Issue → Cloud Agent → PR → human review → redeploy.

**Premise:** participants deploy the already-implemented TODO app, onboard the SRE Agent, and witness the end-to-end loop close.

> **Framing:** this section is a *follow-along reference of an end-to-end workflow*, not a fork-this-exact-repo exercise. Participants may reproduce it in their own repo. The point is the shape of the loop, not specific branch/CD mechanics.

> **Timing reality:** the full loop is **~20–45 min wall-clock** (alert evaluation window → SRE investigation → issue → Cloud Agent pickup → PR → review → container rebuild/redeploy → metric recovery → alert auto-resolve). Most participants won't complete it live, which is fine — the intro teaser carries the payoff, and a pre-recorded run is available as a buffer.

### Phases (numbered for self-pacing)

1. **Deploy** — one-command script wrapping `az deployment group create` + container build + SWA deploy. Bicep provisions: ACR, ACA environment + app, SWA, Log Analytics workspace, Application Insights, and an alert rule scoped to the target endpoint's 5xx rate. Ensure alert auto-resolve is enabled so "alert clears" actually fires.
2. **Onboard SRE Agent** — deploy SRE Agent to the resource group; grant scopes (Monitor Reader on RG, App Insights reader, repo read access on GitHub via PAT or GitHub App); point it at the alert rule + repo.
3. **Inject incident** — deploy a known-broken version of the priority handler (provided); the endpoint starts returning 500. (How you trigger the redeploy depends on your own repo/CD setup — branch mechanics are deliberately left open.)
4. **Watch the loop close** — alert fires → SRE Agent investigates → correlates the failure with the running build (the app surfaces its build SHA/version in telemetry + a `/version` endpoint, so correlation is grounded rather than guessed) → opens a GitHub Issue using the workshop's issue template, containing the diagnosis → Copilot Cloud Agent picks up the issue → opens a PR with the proposed fix → participant reviews / merges → redeploys → alert clears.
5. **(Stretch) Second scenario** — config-error variant (e.g., missing env var) for participants who want a second incident type.

### Materials provided for SRE section

- Bicep templates (`infra/main.bicep`)
- Pre-flight validation script (`scripts/preflight.sh`) — checks Azure login + subscription rights + resource-provider registration, Copilot/Cloud Agent enablement, required tools/models, and runs `squad doctor`. Intended to be run **the day before**, not during the workshop.
- One-command deploy script (`scripts/deploy.sh` with a `make deploy` wrapper)
- Build-version wiring: app emits its build SHA/version into App Insights and exposes a `/version` endpoint, so the SRE Agent can ground its correlation in the actually-running build
- Reset / re-arm script (`scripts/reset.sh`) so the incident can be run more than once
- SRE Agent onboarding walkthrough with screenshots (because UI flows change frequently)
- GitHub Cloud Agent setup guide: PAT / GitHub App permissions, issue template the SRE Agent uses (Cloud Agent simply opens a PR — we don't prescribe a "good" GitHub setup beyond that)
- Known-broken priority-handler version (provided as a branch or a patch you can apply in your own repo) + optional config-error variant
- Troubleshooting guide: "the alert isn't firing yet" / "the SRE Agent isn't seeing logs" / "Cloud Agent didn't pick up the issue" / "PR didn't deploy"
- Teardown guide / `make destroy` script + a tag-based sweeper the facilitator runs afterward to catch resources that `destroy.sh` missed (Log Analytics soft-delete + name collisions bite)

---

## Recap section (~15 min, live)

Group reflection prompts:
- What surprised you?
- Which Plan approach clicked for your team's style?
- Which Squad skill would you add to your day-to-day first?
- What concerns or limits did you hit?

"Where to go further" pointers per section:
- **Plan:** build a custom Plan skill; contribute to OpenSpec; explore SpecKit constitution patterns
- **Implement:** build a skill library for your team; experiment with role specialization; vary model assignments by cost target; for the Security role, point at **GitHub Advanced Security (GHAS)** and **MDASH** — Microsoft's multi-agent vulnerability-detection system (Auditor→Debater→Prover; topped Claude Mythos on CyberGym; surfaced in Microsoft Defender) — as the real-world tooling. MDASH being multi-agent is a neat callback to the Squad theme. Kept out of scope in-workshop to keep the message focused.
- **Operate:** extend the SRE→Cloud loop to other Azure services; add Slack/Teams alert routing; security-review of agent scopes; chaos-engineering pairing

---

## Reference repo layout

```
sdlc-workshop-todo/
├── README.md                    # one-page overview + links to labs
├── prerequisites.md             # exact prereqs + setup steps
├── specs/
│   ├── plan-agent.md            # reference spec via /plan
│   ├── openspec/                # reference OpenSpec project
│   └── speckit/                 # reference SpecKit project
├── app/
│   ├── backend/                 # FastAPI TODO API
│   └── frontend/                # React app (SWA-deployable)
├── squad/
│   ├── squad.yaml               # 8 roles + 3-tier model assignments (MAI-Code-1-Flash / Codex / Opus)
│   └── skills/                  # 5 pre-built skills
├── infra/
│   └── main.bicep               # ACR, ACA, SWA, LAW, AppInsights, alert rule
├── scripts/
│   ├── preflight.sh             # day-before checks: Azure rights, Copilot/Cloud Agent, tools/models, `squad doctor`
│   ├── deploy.sh                # one-command deploy
│   ├── reset.sh                 # re-arm the incident / reset app state
│   └── destroy.sh               # teardown
├── labs/
│   ├── 01-plan/
│   │   ├── README.md            # comparison + decision aid
│   │   ├── plan-agent.md
│   │   ├── openspec.md
│   │   └── speckit.md
│   ├── 02-implement/            # Squad lab + skill exercises + memory walkthrough
│   └── 03-sre/                  # deploy + onboard + incident + watch the loop
├── facilitator/
│   ├── notes.md                 # timing, what to demo live, common questions
│   └── teardown.md              # how to clean up Azure resources
└── .github/
    ├── workflows/               # CI/CD: build container → push ACR → deploy ACA + SWA
    └── ISSUE_TEMPLATE/          # template the SRE Agent uses for diagnosis issues
```

Slides are **not** in this repo (separate Deckio or slide repo).

---

## Notable design risks

1. **Product availability** — Azure SRE Agent and Copilot Cloud Agent are evolving products. Need a **validation milestone** that exercises the end-to-end SRE→Issue→Cloud Agent→PR flow against the current product surfaces before publishing/running the workshop.
2. **Cost guardrails** — per-participant ACA + SWA + Log Analytics + App Insights + SRE Agent has real cost. Provide cost estimate in `prerequisites.md` and ensure `destroy.sh` reliably cleans up.
3. **GitHub access for SRE Agent** — needs PAT or GitHub App with `issues:write` and `contents:read`. Document the permission grant carefully and recommend least-privilege.
4. **Pace heterogeneity** — buffet philosophy is great but some participants will get stuck. Provide a "skip-ahead checkpoint" per section: pre-baked artifact + branch tag so they can jump forward without finishing the prior section. Facilitators actively guide stuck participants; the "pick any section" design exists to give a stuck participant a start point for the *next* section, not as a self-service golden path.
5. **Tool & model drift** — OpenSpec / SpecKit / Plan Agent UIs evolve, and model names/availability change fast (MAI-Code-1-Flash / Codex / Opus may be renamed, deprecated, or not enabled on a given org's plan). Pin tool versions in `prerequisites.md`, add a "tested on" date to each lab handout, and provide a fallback model mapping in `squad.yaml`.
6. **Pre-flight / subscription access** — SRE Agent + ACA need subscription-level rights many corporate users lack (resource-provider registration, RBAC/service-principal creation) plus Cloud Agent enablement. If people provision during the workshop, the first half hour is lost. Mitigation: `scripts/preflight.sh` run **the day before**, plus a clear permissions checklist in `prerequisites.md`.
7. **Loop latency** — the SRE→Cloud loop is ~20–45 min wall-clock; the 90-second intro teaser therefore cannot be truly live. Pre-stage/pre-record the teaser; treat the live in-workshop run as best-effort content insurance.

---

## Decisions resolved in review (2026-06-07)

- **In-memory app DB** — no external datastore or migration tooling; data resets on redeploy, accepted as out of scope.
- **Teaser** — pre-recorded as a buffer *and* run live in-workshop (content insurance, given loop latency).
- **Follow-along, not fork** — Operate is an end-to-end-workflow reference; branch/CD mechanics left open.
- **Build-version correlation** — app surfaces build SHA/version (telemetry + `/version`) so the SRE Agent grounds its diagnosis.
- **Models** — 3 tiers: MAI-Code-1-Flash (cheap) / Codex (medium) / Opus (high); validate with `squad doctor`.
- **Pre-flight scripts** — `scripts/preflight.sh` run the day before.
- **Security out of scope** — incident stays a 500, not a security bug; GHAS + **MDASH** (Microsoft's multi-agent vuln scanner, in Defender) noted only as "go further."
- **Secrets** — connection strings (kept simple; no managed-identity deep-dive).
- **Cloud Agent** — opening a PR is enough; no prescribed "good" GitHub setup.
- **No pre-seeded memories** — memory is demonstrated by building it live.
- **Learning objectives** — added per section (Plan / Implement / Operate).

---

## Open items / nice-to-haves (not blocking)

- Decide on a slide tool (Deckio vs. Marp vs. PowerPoint) — out of repo regardless
- Decide whether the SWA deployment uses GitHub Actions integration (typical) or `swa deploy` CLI (shows the seams)
- Confirm Python framework choice — defaulting to FastAPI; switching to Flask is cheap if preferred
- Optional: 2-page printable "cheat sheet" handout summarizing the three Plan tools

---

## Implementation todos

Tracked in the session SQL store. High-level groupings:

- **R. Repo scaffolding** — create the reference repo skeleton
- **A. App build** — FastAPI backend + React frontend implementation
- **P. Plan section materials** — three reference specs + three per-tool guides + comparison aid + labs
- **S. Squad section materials** — squad.yaml (3-tier models) + 5 skills + live memory walkthrough + labs
- **I. Infra + deploy** — Bicep + preflight/deploy/reset/destroy scripts + build-version wiring (`/version` + telemetry) + GH Actions CI/CD
- **O. SRE section materials** — known-broken handler version + SRE Agent onboarding guide + Cloud Agent setup guide + issue template + troubleshooting + labs
- **F. Facilitator materials** — facilitator notes + per-section learning objectives + recap prompts + prerequisites + teardown + post-workshop resource sweeper
- **D. Slide deck** — separate repo (out of the workshop repo)
- **V. Validation** — end-to-end dry-run of the SRE→Cloud Agent loop against current product surfaces
