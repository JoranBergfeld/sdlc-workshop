---
name: "spec-to-tasks"
description: "Turn a Plan-section spec in specs/ into a concrete implementation task checklist under docs/tasks/."
domain: "planning"
confidence: "high"
source: "manual"
---

## Context

Apply this skill when the user wants to convert a spec into an executable checklist — it
connects Plan to Implement. Trigger it conversationally, e.g.:

> Use the spec-to-tasks skill to turn `specs/plan-agent.md` into an implementation checklist.

Default to `specs/plan-agent.md` when no path is given. This is a knowledge pattern, not
a CLI command.

## Patterns

- Stay self-contained — use only repository files. Do not implement the feature or
  contact external systems.
- Reject spec paths outside `specs/`; the workshop keeps planning artifacts under `specs/`.
- Keep tasks small enough that one owner can complete each. Owners are **workstreams**
  (backend, frontend, docs, tests), so the checklist works whether one Copilot agent or
  a multi-agent Squad executes it.
- Include validation commands, expected results, and a commit message for every task.

Concrete steps:

1. Read the selected spec from `specs/`.
2. Extract the feature goal, affected user flows, data-shape changes, acceptance
   criteria, and non-goals.
3. Identify affected areas: backend models/store/routes/pytest; frontend
   types/api client/components/Vitest; docs and labs; infra or CI only if deployment
   behavior changes.
4. Write the checklist to `docs/tasks/`. For `specs/plan-agent.md` use
   `docs/tasks/spec-checklist.md`; for another spec use the same base name with the
   `-checklist.md` suffix.
5. Order tasks tests-first: failing backend tests → backend model/store/route → failing
   frontend tests → frontend type/api/component → docs → final review.
6. Assign one primary workstream and one reviewer workstream per task.
7. Use the real stack commands: `cd app/backend && uv run pytest` and
   `cd app/frontend && npm test -- --run`.
8. End with a `Definition of done` section.

## Examples

```markdown
# Implementation checklist: <feature>

Source spec: specs/plan-agent.md

## Task 1: Backend tests
- Primary workstream: tests
- Reviewer workstream: backend
- Files:
  - app/backend/tests/test_todos.py
- Steps:
  - [ ] Add a failing test for the behavior named in the spec.
  - [ ] Run `cd app/backend && uv run pytest` and confirm the expected failure.
  - [ ] Commit with a conventional-commit message after implementation passes.
- Validation:
  - Command: cd app/backend && uv run pytest
  - Expected: all backend tests pass.

## Definition of done
- Backend and frontend tests pass.
- Each acceptance criterion maps to at least one task.
```

## Anti-Patterns

- Implementing the feature instead of planning it.
- Writing the checklist outside `docs/tasks/`, or pointing it at a spec outside `specs/`.
- Tasks too big for one owner, or missing validation commands.

## Done criteria

- The checklist file exists under `docs/tasks/` and references the source spec path.
- Every acceptance criterion maps to at least one task.
- Every task has a primary workstream, reviewer workstream, files, steps, validation command, expected result, and commit message.
