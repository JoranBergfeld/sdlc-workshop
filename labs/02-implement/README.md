# 🛠️ Implement Station — Build with a Squad

> **Station goal:** feel how a *team* of specialized agents changes the way you build, compared with a single-agent chat. Finishing the feature is secondary — the point is the mechanics of the team.

## 📖 Overview

The second station on the SDLC is **implementation**. Here you take a spec — ideally the `priority`-field spec from the Plan station — and hand it to a pre-built **Squad**: eight specialized agents (frontend, backend, docs, tests, devops, reviewer, architect, security) coordinated by a single conversational coordinator. You'll drive them through seven capabilities — **team setup, routing, model selection, response modes, parallel execution, memory, and skills** — and watch the team divide the work.

## 🤔 Why This Matters

A single Copilot chat is one generalist doing everything at one cost and one quality level. Real engineering teams are specialists who route work to whoever owns it, escalate the hard problems, review each other, and remember decisions. A **Squad** brings that shape to agents: cheap models do prose and routine coverage, the strongest model is reserved for data-shape and security judgment, routing picks the right owner, and **memory persists across sessions** so the team stops re-explaining itself. Some of what you'll do here — like a multi-agent status round — a single-agent Copilot literally cannot do. This station makes the leap from "an agent" to "a team of agents" concrete.

## 🎯 What You'll Learn

By the end of this station you can:

- Validate the Squad setup with `squad doctor` and a conversational smoke test.
- Inspect a committed team (**team setup**) and explain why this is a curated 8-role team.
- Predict who handles a change from `.squad/routing.md` (**routing**).
- Read and change per-agent models in `.squad/config.json` (**model selection**).
- Recognise the four **response modes** and trigger them on purpose.
- Fan work out to several agents at once (**parallel execution**) with a concurrency cap.
- Watch team **memory** grow live and change the next interaction.
- Find and apply **Copilot skills** from `.copilot/skills/`, including a ceremonies playbook.
- Pick one implementation task from the menu and start it with the right roles.

> **Squad is experimental (alpha).** These steps were written and validated against
> **squad v0.9.1** (`@bradygaster/squad-cli`). Commands and output may drift in newer
> releases — if something looks different, trust the live tool over the script.

## 🧠 How Squad Works (read this first)

Squad is **conversational**. You do not call individual commands to "run a skill" or
"spawn the backend". You launch the interactive shell and talk to a **coordinator**:

```bash
squad
```

The coordinator reads `.squad/` (team, routing, config, charters, decisions) and the
shared **Copilot skills** in `.copilot/skills/`, and decides who does the work. A
handful of real subcommands support that loop —
`squad doctor`, `squad status`, `squad memory`, `squad cost` — but the work itself
happens in conversation.

Throughout this lab, prompts shown in a chat block are typed **inside the `squad`
session**. Shell blocks (with `$`-style commands) are typed in your normal terminal.

## 🏗️ The Team at a Glance

One coordinator reads `.squad/` and dispatches to eight specialized roles, each pinned
to a model tier that matches how high-stakes its work is:

```
                        ┌──────────────────┐
   you (chat)  ───────▶ │   Coordinator    │  reads .squad/ (team, routing,
                        │  (reads .squad/) │  config, charters, memory) +
                        └────────┬─────────┘  .copilot/skills/
                                 │ routes by path / name / "Team, …"
          ┌──────────────┬───────┼───────┬──────────────┐
          ▼              ▼       ▼        ▼              ▼
     frontend        backend   docs    tests   …  reviewer · architect · security
   gpt-5.3-codex   opus-4.6   Flash    Flash       (medium / high / high tiers)
     (medium)       (high)    (cheap)  (cheap)
```

Cheap models do prose and routine coverage; the expensive model is reserved for
data-shape, architecture, and security judgment. The full mapping lives in
`.squad/config.json` and is mirrored in each role's charter — you'll explore it in
**Feature 3**.

## 🚦 Before You Start

> **Register the Squad agent first.** You can drive Squad's coordinator two ways: the
> `squad` CLI (used throughout this lab) **and** as a Copilot agent you pick from the
> **VS Code agent dropdown** or the **GitHub Copilot CLI agent picker**. That picker
> entry comes from `.github/agents/squad.agent.md`, which **`squad init` generates**.
> This workshop repo already commits that file, so if you cloned this repo the **Squad**
> agent is already in the dropdown — no action needed. **If it isn't there — for example,
> you skipped ahead and are following along in your own repository instead of this one —
> run `squad init` once** to create `.github/agents/squad.agent.md` and register the
> agent. In this repo `squad init` runs in **upgrade** mode and leaves your committed
> `.squad/` team untouched.

1. Confirm you are at the repository root and the app from the Plan/Implement build exists under `app/backend/` and `app/frontend/`.
2. Validate the Squad setup:

   ```bash
   squad doctor
   ```

   Expected: every `.squad/` check passes (directory, `config.json`, `team.md` with a
   `## Members` header, `routing.md`, `agents/`, `casting/registry.json`, `decisions.md`,
   Node ≥ 22.5). Two environmental warnings about `vscode-jsonrpc` and `@github/copilot-sdk`
   are normal and harmless.

   > `squad doctor` validates the **shape** of `.squad/`. It does **not** prove the
   > models exist, the roles are "correct", or that the coordinator will route as you
   > expect — that is what the smoke test below is for.

3. Smoke-test the live coordinator. Launch `squad` and ask a few factual questions:

   ```text
   > Who is on the team?
   > Who handles changes under app/backend?
   > List the available skills.
   ```

   You should see the eight roles, a backend answer, and the six skills. Leave the
   session open — you'll keep using it.

## 1️⃣ Feature 1 — Team setup

This repo ships a **prebuilt, post-`init` Squad**. The team already exists in `.squad/`,
so you learn team setup by **inspecting** it rather than generating it.

Open these files and connect them:

- `.squad/team.md` — the roster: frontend, backend, docs, tests, devops, reviewer, architect, security (plus the system agents `scribe` and `ralph`).
- `.squad/agents/<role>/charter.md` — each role's identity, what it owns, boundaries, model, and voice.

> **Why eight roles?** A fresh `squad init` usually proposes a smaller **3–7 member**
> team. This workshop deliberately commits an expanded **8-role** team so every SDLC
> responsibility (build, test, ship, review, secure, design) is visible. That trade-off
> is stated at the top of `.squad/team.md`.

In the `squad` session, try a customization prompt (you don't have to keep the change):

```text
> Add a temporary "product" role focused on participant clarity, then show me the updated roster.
```

> **Seeing a fresh `squad init`:** running `squad init` *in this repo* triggers
> **upgrade** mode, not the fresh team proposal — because `.squad/` already exists. To
> see the proposal flow, your facilitator runs `squad init` in a throwaway empty
> directory. You don't need to do that here.

## 2️⃣ Feature 2 — Routing

`.squad/routing.md` is a path → owner table. The coordinator uses it to pick who works.

Predict, then verify. From the routing table, who owns each of these?

- A change to `app/backend/app/models.py`
- A change to `app/frontend/src/components/PrioritySelect.tsx`
- A new GitHub Actions workflow

Then confirm in the `squad` session:

```text
> If I change the priority sorting in the API, who picks it up and who reviews it?
```

You can also route **by name** instead of by path:

```text
> backend, add a failing test for high→medium→low sort order.
```

## 3️⃣ Feature 3 — Model selection

Per-agent models live in `.squad/config.json` under `agentModelOverrides`. Open it:

| Tier | Model | Roles |
|------|-------|-------|
| cheap | `MAI-Code-1-Flash` | docs, tests |
| medium | `gpt-5.3-codex` | frontend, devops, reviewer |
| high | `claude-opus-4.6` | backend, architect, security |

Cheap models do prose and routine coverage; the expensive model is reserved for
data-shape, architecture, and security judgment. Each charter's `## Model` section
mirrors the same choice.

> **About `MAI-Code-1-Flash`:** this is Microsoft's new low-cost model in GitHub
> Copilot. It is **not** in Squad's built-in model catalog, and it is currently
> available on individual Copilot plans rather than Business/Enterprise. We commit it
> on purpose to show a real "cheap tier". If it isn't available to you, the coordinator
> falls back to a fast-tier model such as `claude-haiku-4.5` — the lab still works.

Squad resolves a model with a **5-layer, first-match-wins** hierarchy:

1. Per-agent config (`agentModelOverrides.{agent}`) ← what this repo uses
2. Global `defaultModel`
3. Session directive ("always use opus")
4. Charter `## Model` preference
5. Task-aware auto-selection → default `claude-haiku-4.5`

Try a session-level override and an economy hint inside `squad`:

```text
> For this session, always use claude-opus-4.6 for reviews.
> Turn on economy mode and explain what changes.
```

Economy mode only shifts the *automatic* layers — your explicit per-agent overrides
still win.

## 4️⃣ Feature 4 — Response modes

Squad picks one of four modes automatically based on complexity. You can feel the
difference and override on purpose.

| Mode | ~Time | What happens | Trigger it |
|------|-------|--------------|------------|
| Direct | 2–3s | Coordinator answers from context, no agent | `> what port does the backend use?` |
| Lightweight | 8–12s | One agent, no charter/history | `> use lightweight mode to fix the README typo` |
| Standard | 25–35s | One agent with full context | `> backend, refactor the store module` |
| Full | 40–60s | Several agents in parallel | `> Team, build the priority feature` |

After a request, ask:

```text
> what response mode was used for that last task?
```

## 5️⃣ Feature 5 — Parallel execution

A prompt that starts with **"Team, …"** fans work out to every relevant agent at once.
A **design-review ceremony** runs first (see Feature 7), then agents work in parallel.

```text
> Team, build the priority feature end-to-end: backend sort, frontend toggle, tests, and a docs note.
```

Watch the coordinator spawn backend, frontend, tests, and docs together. You can cap
concurrency when you want to keep an eye on cost or output:

```text
> Run at most two agents at a time.
```

> **Facilitator demo vs participant run:** a full parallel fan-out needs an
> authenticated Copilot session, model quota, and a couple of minutes. If you're short
> on either, watch the facilitator run it once and inspect the resulting diffs and
> `.squad/decisions/inbox/` entries yourself.

## 6️⃣ Feature 6 — Memory (watch it grow)

Squad's memory is **local `.squad/` files**, and this workshop demonstrates it growing
**live**. Do not pre-seed memories.

- Team brain: `.squad/decisions.md` — every agent reads it before working.
- Personal memory: `.squad/agents/<role>/history.md` — only that agent reads its own.

Do this:

1. Run a status round before creating any workshop memory:

   ```text
   > Run a status round focused on a first pass at the priority feature.
   ```

   This uses the **`status-round`** skill (introduced in Feature 7) — a stand-up-style
   round across workstreams. Roles with nothing to recall should honestly say
   `No live workshop memory yet`.

2. Establish one durable decision as a user directive:

   ```text
   > Always sort priority high first, then medium, then low; existing seeded items default to medium.
   ```

3. Inspect where it landed (in your terminal):

   ```bash
   cat .squad/decisions.md
   ```

   The local CLI bridge can do the same explicitly if you prefer:

   ```bash
   squad memory search --query "priority"
   squad memory audit
   ```

4. Run a second status round and compare:

   ```text
   > Run a status round focused on a second pass, after the priority decision.
   ```

   - What changed in the Memory note column?
   - Did any role give a more specific next task?
   - Did the memory reduce repeated explanation?

If your store already has unrelated entries, leave them alone. The point is to create
**one** new workshop-relevant fact live and watch it influence the next interaction.

## 7️⃣ Feature 7 — Skills (and a ceremonies playbook)

Skills are reusable **knowledge files** at `.copilot/skills/<name>/SKILL.md`. They are
**Copilot skills** — any Copilot agent reads them when relevant, including each Squad
role driving this lab. There is no `squad skill run` command.

> **Heads-up:** `.copilot/skills/` also contains Squad's own **system** skills (routing,
> reviewer protocol, economy mode, and the like) — a few dozen directories in total.
> The **six workshop skills** are the ones in the table below. A bare "what skills exist?"
> prompt may return nothing useful or an overwhelming list, so be explicit and anchor on
> the path:

```text
> Look in .copilot/skills/ and, focusing on the six workshop skills (status-round, spec-to-tasks, generate-adr, doc-freshness-audit, codebase-onboarding-tour, ceremonies), tell me what each one does and when it applies.
```

This workshop ships six:

| Skill | Apply it conversationally |
|-------|---------------------------|
| `status-round` | `> Run a status round focused on the broken priority handler.` |
| `spec-to-tasks` | `> Use the spec-to-tasks skill to turn specs/plan-agent.md into a checklist.` |
| `generate-adr` | `> Use generate-adr to record using the existing DELETE endpoint for bulk delete.` |
| `doc-freshness-audit` | `> Use doc-freshness-audit to check the labs against the current code.` |
| `codebase-onboarding-tour` | `> Use the onboarding-tour skill to orient me in this repo.` |
| `ceremonies` | `> Run a design review before we add bulk delete.` |

The **`ceremonies`** skill is an example of wrapping a workflow into a skill. It is the
*facilitation playbook* Copilot follows to run a ceremony on demand:

- **Design review** — before a multi-step change on shared systems.
- **Retrospective** — after a build failure, test failure, or rejected change.

```text
> Run a retrospective on the failed priority-sort build.
```

## 📋 Lab task menu

Pick **one** task. You do not need to complete all three. Drive each one
conversationally inside `squad`, letting routing pick the roles.

### Option A: Implement the priority feature

Use the spec from the Plan section. A good opening prompt:

```text
> Team, implement the priority feature from specs/plan-agent.md. Tests first.
```

Roles you should see involved: tests (failing-first), backend (`Priority`,
`TodoCreate.priority`, `TodoUpdate.priority`, `migrate_priorities`,
`/todos?sort=priority`), frontend (`PrioritySelect`, priority display, sort toggle),
reviewer (final diff vs spec).

> **Reviewer protocol — the single-specialist case.** A reviewer rejection is normal
> here (it's what triggers a Retrospective). Squad's lockout rule then asks a *different*
> agent to revise — but this team has only one backend engineer (`vader`) and one
> frontend engineer (`luke`), so a rejected change in their domain has no peer to hand
> to. Route the revision to the architect (`yoda`), who fixes it under the specialist's
> contract, or tell the Coordinator to lift the lockout. Don't let it reassign a backend
> fix to the tester (`chewie`).

Validation (your terminal):

```bash
cd app/backend && uv run pytest
cd app/frontend && npm test -- --run
```

### Option B: Add bulk delete

Add a UI flow to select multiple to-do items and delete them. Keep v1 simple — call the
existing `DELETE /todos/{todo_id}` once per selected item from the frontend.

```text
> architect, confirm we don't need a new endpoint for bulk delete, then frontend + tests build it.
```

Roles: architect (confirms no new endpoint), frontend (selection state, button,
empty-selection messaging), tests (deletion + disabled-when-empty), docs (note if
behavior changes).

Validation:

```bash
cd app/frontend && npm test -- --run
```

### Option C: Fix the broken priority handler branch

Use the deliberately broken sorting implementation supplied for the Operate story.
Reproduce, regression-test, fix, and keep notes for the SRE section.

```text
> Team, the broken-priority-handler branch sorts wrong. Reproduce it, write a regression test, and fix it.
```

Roles: backend (reproduce `/todos?sort=priority` failure), tests (failing regression),
reviewer (fix restores high→low without touching unrelated routes), devops (does the
fix affect build-version/deploy wiring?).

Validation:

```bash
cd app/backend && uv run pytest
```

## 🌱 Stretch

Choose one if you finish early.

### Modify the Squad

Make one controlled change and re-validate with `squad doctor`:

- Move `reviewer` from `gpt-5.3-codex` to `claude-opus-4.6` in `.squad/config.json` for a high-stakes review.
- Move `docs` from `MAI-Code-1-Flash` to `gpt-5.3-codex` and compare output quality.
- Add a temporary `product` role focused on participant clarity (charter + roster + routing row).

```bash
squad doctor
```

Discuss whether the change improved the work enough to justify the model cost.

### Write a seventh skill

Create `.copilot/skills/<name>/SKILL.md` for one recurring chore. Good candidates:

- `test-failure-summarizer` — turns failing pytest/Vitest output into likely owners.
- `lab-checkpoint-writer` — summarizes what a participant completed and where to resume.
- `release-note-drafter` — writes a short participant-facing change summary.

Use the real skill shape: frontmatter (`name`, `description`, `domain`, `confidence`,
`source`) then `## Context`, `## Patterns`, `## Examples`, `## Anti-Patterns`.

## ✅ Wrap-up checkpoint

Before leaving this lab, make sure you can answer:

- Which role owns backend data-shape decisions, and where is that written?
- Which role owns a participant-facing README update?
- Why is a cheap model like `MAI-Code-1-Flash` useful even when stronger models exist?
- What changed after you created a memory live?
- How would you trigger Full (parallel) mode on purpose, and what runs first?
- Which task would you hand to the Squad next?
