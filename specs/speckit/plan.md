# Implementation Plan: TODO Priority Field

## Summary
Implement priority as a small full-stack feature across FastAPI models, in-memory store migration, API sorting, React types, form controls, badges, and sort UI.

## Phase-gated artifact chain
1. `constitution.md` defines workshop guardrails and the authoritative API contract principle.
2. `spec.md` defines user-visible requirements and acceptance scenarios.
3. `plan.md` maps the requirements to backend, frontend, and verification work.
4. `tasks.md` breaks the plan into executable implementation tasks.

## Technical context
Backend uses FastAPI, Python 3.12, Pydantic v2, pytest, and an in-memory store. Frontend uses React, TypeScript, Vite, Tailwind CSS, Vitest, and React Testing Library.

## Backend plan
Add `Priority`, `PRIORITY_RANK`, priority fields on `Todo`, `TodoCreate`, and `TodoUpdate`, `migrate_priorities()`, and `sort=priority` handling in `GET /todos`.

## Frontend plan
Add the priority type, `PrioritySelect`, priority submission in `AddTodoForm`, priority badge display in `TodoItem`, and `SortToggle` that calls the API with `sort=priority`.

## Verification plan
Backend tests cover default priority, explicit priority, PATCH priority update, seeded migration, invalid priority rejection, and high-to-low sorting. Frontend tests cover default selector value, submitted priority, rendered priority badge, and sort toggle API behavior.

## Constitution check
The plan stays in workshop scope, keeps the API contract authoritative, migrates seeded data in memory, exposes user-visible behavior, and requires tests for the contract.
