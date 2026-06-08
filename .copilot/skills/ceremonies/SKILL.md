---
name: "ceremonies"
description: "Facilitate two lightweight ceremonies with Copilot — a design review before a multi-step change and a retrospective after a failure — as a repeatable, scriptable pattern."
domain: "engineering-practice"
confidence: "high"
source: "manual"
---

## Context

Apply this skill to run a **ceremony**: a short, structured checkpoint that happens
*around* the work rather than as part of it. Even with a single Copilot agent, pausing
to align before a risky change — and to reflect after a failure — keeps work focused.

The two ceremonies in this workshop are:

- **Design review** — before a multi-step change that touches shared systems (e.g. the
  API contract the frontend consumes).
- **Retrospective** — after a build failure, test failure, or rejected change.

Trigger it conversationally, e.g.:

> Run a design review before we add bulk delete.
>
> Run a retrospective on the failed priority-sort build.

This is a knowledge pattern, not a CLI command.

## Patterns

A ceremony is **facilitated by Copilot**, time-boxed, and ends with owned action items.
Keep it focused — the goal is alignment, not a meeting for its own sake.

### Design review (before a multi-step change)

Run when a change will touch more than one layer (backend + frontend, or code + infra).

1. Restate the task and requirements in one or two sentences.
2. Agree on the interfaces/contracts between components (e.g. the `/todos` response
   shape the frontend will consume).
3. Identify risks and edge cases (empty selection, legacy items, migration).
4. Assign action items — one owner per item (the owner may be a person, a workstream,
   or a follow-up Copilot task).

### Retrospective (after a failure)

Run after a build/test failure or a rejected change.

1. What happened? Facts only — no blame.
2. Root-cause analysis — the actual cause, not the symptom.
3. What should change? Concrete, testable changes.
4. Action items for the next iteration — one owner each. Write durable lessons to
   `docs/decisions.md` so the project remembers them.

## Examples

```markdown
## Design review: bulk delete
Task: let the user select multiple to-do items and delete them.

Contracts:
- Backend → reuse `DELETE /todos/{id}`; no new endpoint in v1.
- Frontend → issue one delete per selected item; never delete client-side only.

Risks:
- Empty selection (mitigation: disable the action when nothing is selected).

Action items:
- [ ] tests: failing Vitest for delete + disabled-when-empty
- [ ] frontend: selection state, button, empty-selection messaging
```

```markdown
## Retrospective: priority-sort build failure
What happened: `/todos?sort=priority` returned low→high.
Root cause: comparator sorted ascending on the enum's declaration order.
Change: sort by an explicit weight map {high:0, medium:1, low:2}, covered by a test.
Action items:
- [ ] backend: add weight map + regression test
- [ ] docs/decisions.md: record "priority order is high→medium→low"
```

## Anti-Patterns

- Running a ceremony with no owned action items — alignment without accountability.
- Letting a retrospective assign blame instead of root cause.
- Treating a ceremony as a code task — it produces decisions and action items, not code.

## Done criteria

- The ceremony produces a short, structured record (the formats above).
- Every action item has exactly one owner.
- A retrospective records at least one durable lesson in `docs/decisions.md`.
