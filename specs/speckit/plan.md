# Implementation Plan: SDLC Workshop TODO App

## Summary
Build a FastAPI backend and a React frontend over an in-memory seeded store, with priority-aware TODOs and operability endpoints.

## Phase-gated artifact chain
1. `constitution.md` defines workshop guardrails and the authoritative API contract.
2. `spec.md` defines user-visible requirements and acceptance scenarios.
3. `plan.md` maps requirements to backend, frontend, and verification work.
4. `tasks.md` breaks the plan into executable tasks.

## Technical context
Backend: FastAPI, Python 3.12, Pydantic v2, pytest, in-memory store. Frontend: React, TypeScript, Vite, Tailwind CSS, Vitest, React Testing Library. Operability: `/health`, `/version` (`BUILD_SHA`), and optional Azure Monitor telemetry.

## Backend plan
Define `Priority` / `PRIORITY_RANK` and `Todo` / `TodoCreate` / `TodoUpdate`; implement the seeded store with `migrate_priorities()` and `reset_store()`; implement CRUD routes with correct status codes and `404` handling; implement `/health` and `/version`; sort `priority` high-to-low.

## Frontend plan
Define types and the API client; build `AddTodoForm` + `PrioritySelect`, `TodoList` / `TodoItem`, and `SortToggle`; display the build version from `/version`.

## Verification plan
Backend tests cover CRUD, default priority, seeded migration, `404`s, and priority sorting. Frontend tests cover add, list rendering, sort toggle, and API behavior.

## Constitution check
The plan stays in workshop scope, keeps the API contract authoritative, uses a seeded in-memory store, builds in operability, and requires tests for the contract.
