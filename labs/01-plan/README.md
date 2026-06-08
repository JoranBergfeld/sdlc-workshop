# 🧩 Plan Station — Spec the App Three Ways

> **Station goal:** produce a usable spec for the workshop TODO app, and leave knowing how to *choose* a planning approach that fits your team — not having mechanically completed all three.

## 📖 Overview

The first station on the SDLC is **planning** — turning an idea into a spec precise enough that an agent (or a teammate) could build the thing without guessing. This is where "spec-driven development" earns its keep: a good spec is the contract the Implement station's Squad builds against and the Operate station runs in production.

You'll spec the **same target — the workshop's TODO app — three different ways** and compare the results. The point isn't the app (it already exists in this repo); it's feeling how three tools, from lightweight to ceremony-heavy, change what you produce and how the work flows.

## 🤔 Why This Matters

When Copilot was just inline autocomplete, "planning" lived in your head. As Copilot becomes an **agent that implements multi-step work**, the quality of your spec becomes the single biggest lever on the quality of the result. Vague spec in, vague implementation out. This station makes that lever visible by specifying the *same application* at three different levels of rigor — so you can match the rigor to the situation instead of always over- or under-investing.

## 🎯 What You'll Learn

By the end of this station you can:

- Describe the three spec approaches — **Plan Agent**, **OpenSpec**, **SpecKit** — and the trade-offs between them.
- Produce a usable spec for a small application with the tool you pick.
- Choose a planning approach that fits your team's install constraints, governance needs, and appetite for ceremony.

## 🧱 The Target: The Workshop TODO App

Every path specs the **same** application so the comparison is apples-to-apples — the very app that ships in this repo under `app/`:

> A small full-stack **TODO app** as the workshop's running example. A **FastAPI** backend (Pydantic v2) over an **in-memory, seeded store**, and a **React + TypeScript** frontend. TODO items have `id`, `title`, `completed`, `priority` (`low`/`medium`/`high`, default `medium`), and `created_at`. The REST API exposes `GET /health`, `GET /version`, `GET /todos` (`sort=created|priority`, high-to-low), and `POST`/`PATCH`/`DELETE /todos`. Seeded legacy items without a priority migrate to `medium`. The UI lists, adds (with priority), completes, deletes, and sorts TODOs, and shows the running build version.

It's small enough to spec in ~20–30 minutes, but realistic enough to surface API contract, data-shape, frontend, testing, and operability concerns — exactly the places where the three tools differentiate. Because the **Operate station** later deploys and breaks this same app, the `/version` and priority-sort details in your spec are the ones that matter downstream.

## 🍽️ How This Station Works — Buffet, Not Menu

This is a **buffet station, not a sequential menu**. You pick **one** tool, use it to spec the app, then compare your output against the two **reference specs** (already authored with the other two tools) that ship in this repo. You're free to try all three and compare procedures and results — but you are not expected to.

```
                ┌─────────────┐
   Same app ───▶│  Pick ONE   │──────▶  Your spec
  (in app/)     │   tool      │
                └─────────────┘
                      │
                      ▼  compare against
        ┌───────────────────────────────┐
        │  2 reference specs you didn't  │
        │  author (in specs/)            │
        └───────────────────────────────┘
```

## ⚖️ The Three Tools at a Glance

| Tool | Primary artifact | Best fit | Trade-off | Reference spec | Lab handout |
|---|---|---|---|---|---|
| **Plan Agent** | Conversational Markdown spec from `/plan` | Fast drafting, zero extra install | Least structured; easy to let drift unless saved carefully | [`specs/plan-agent.md`](../../specs/plan-agent.md) | [`plan-agent.md`](plan-agent.md) |
| **OpenSpec** | Versioned change folder under `openspec/changes/todo-app/` | Lightweight governance + reviewable spec history | Requires learning a small file convention | [`specs/openspec/changes/todo-app/`](../../specs/openspec/changes/todo-app/) | [`openspec.md`](openspec.md) |
| **SpecKit** | Phase-gated constitution → spec → plan → tasks | Teams adopting a formal spec-driven workflow | More ceremony than a small project may need | [`specs/speckit/`](../../specs/speckit/) | [`speckit.md`](speckit.md) |

### When to reach for each

- **Plan Agent** — you need a quick first draft, can't install extra packages, or want to work directly in Copilot CLI or VS Code. The fastest path from idea to usable Markdown.
- **OpenSpec** — you want a durable, version-controlled change record that reviews cleanly in a pull request. The middle ground when Plan Agent feels too loose but SpecKit feels too heavy.
- **SpecKit** — your team wants explicit phase gates, constitution-style guardrails, and a repeatable spec → plan → tasks workflow. Worth the ceremony for larger projects and as a team practice.

## 🚶 Suggested Flow

1. **Read the target** above so you know exactly what "the app" is.
2. **Pick one tool** and open its handout: [`plan-agent.md`](plan-agent.md), [`openspec.md`](openspec.md), or [`speckit.md`](speckit.md).
3. **Produce (or inspect) that tool's TODO-app spec** by following the handout.
4. **Compare your output** with the two reference specs you did *not* author. What did each tool make explicit? What did it leave implicit? Which would you hand to the Squad in the next station?

## 🌱 Stretch

Finished early and want more?

- Run a **second tool** on the same app and diff the two specs — where do they agree, and where does one force a decision the other glosses over?
- Spec an **extension to the app** (e.g., "shareable lists" or "due dates") with the tool of your choice and notice where the lightweight approach starts to strain.

## ✅ Wrap-Up Checkpoint

Before moving on, make sure you can answer:

- Which tool did you use, and what artifact did it produce?
- Where did your spec make the API contract (status codes, `sort=priority`, `/version`) explicit?
- For your team's real constraints (install policy, review process, project size), which approach would you actually reach for — and why?
