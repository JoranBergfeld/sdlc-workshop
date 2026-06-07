---
name: spec-to-tasks
description: Read a workshop spec from specs/ and emit a concrete implementation task checklist under squad/tasks/.
---

# spec-to-tasks

## Purpose

Turn a Plan-section spec into an Implement-section checklist that a Squad can execute. The skill connects Plan to Implement by reading a markdown spec in `specs/` and writing one task checklist file under `squad/tasks/`.

## Inputs

- A spec path under `specs/`. Default to `specs/plan-agent.md` when the user does not provide a path.
- The current repository layout.
- The workshop API contract: FastAPI backend in `app/backend`, React frontend in `app/frontend`, and labs under `labs/`.

## Instructions

- Stay self-contained. Use only files in the repository.
- Do not implement the feature.
- Do not contact external systems.
- Reject spec paths outside `specs/` and explain that the workshop keeps planning artifacts under `specs/`.
- Keep tasks small enough that one role can own each task.
- Include validation commands, expected results, and a commit message for every task.

## Concrete steps

1. Read the selected spec from `specs/`.
2. Extract the feature goal, affected user flows, data-shape changes, acceptance criteria, and any explicit non-goals.
3. Identify affected areas:
   - Backend models, store, routes, and pytest tests.
   - Frontend types, API client, components, and Vitest tests.
   - Docs and labs that mention the feature.
   - Infra or CI only when the spec changes deployment behavior.
4. Write `squad/tasks/spec-checklist.md` for the default `specs/plan-agent.md` input. For a different spec file in `specs/`, use the same base name and the suffix `-checklist.md`.
5. Use this task order when the spec is the priority-field feature:
   - Backend failing tests for priority defaults and priority sorting.
   - Backend model, store, and route implementation.
   - Frontend failing tests for priority selection and sort toggling.
   - Frontend type, API, and component implementation.
   - Docs update for user-facing behavior.
   - Reviewer pass across spec, code, tests, and docs.
6. For each task, assign one primary role and one reviewer role.
7. Include exact validation commands from the workshop stack:
   - `cd app/backend && uv run pytest`
   - `cd app/frontend && npm test -- --run`
8. End the checklist with a `Definition of done` section.

## Checklist file format

The generated checklist must use this structure:

```markdown
# Implementation checklist: spec title

Source spec: specs/plan-agent.md

## Task 1: Backend tests
- Primary role: Tests
- Reviewer role: Backend
- Files:
  - app/backend/tests/test_todos.py
- Steps:
  - [ ] Add a failing test for the behavior named in the spec.
  - [ ] Run the backend test command and confirm the expected failure.
  - [ ] Commit with a conventional-commit message after the implementation passes.
- Validation:
  - Command: cd app/backend && uv run pytest
  - Expected: all backend tests pass.

## Definition of done
- Backend tests pass.
- Frontend tests pass.
- The checklist links each acceptance criterion to at least one task.
```

When generating the real checklist, replace `spec title` with the title from the selected spec and expand the tasks so every acceptance criterion is covered.

## Done criteria

- The checklist file is written under `squad/tasks/`.
- The checklist references the source spec path.
- Every acceptance criterion maps to at least one task.
- Every task has a primary role, reviewer role, files, steps, validation command, expected result, and commit message.
