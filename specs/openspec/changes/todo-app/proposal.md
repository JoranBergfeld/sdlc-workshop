# Create the TODO app

## Why
The workshop needs a small, production-shaped running example that the Plan, Implement, and Operate stations all share. A FastAPI + React TODO app is large enough to show real API, UI, test, and operability concerns but small enough to understand in one session.

## What changes
- Add a FastAPI backend exposing a REST API for TODO items (list, create, update, delete).
- Model TODO items with `id`, `title`, `completed`, `priority` (`low`/`medium`/`high`, default `medium`), and `created_at`.
- Back the API with an in-memory store seeded at startup; `migrate_priorities()` defaults missing `priority` to `medium`.
- Support `GET /todos?sort=created|priority` (priority sorts high to low).
- Expose `GET /health` and `GET /version` for operability.
- Add a React + TypeScript frontend to list, add, complete, re-prioritize, delete, and sort TODOs, and show the build version.

## Impact
- New backend under `app/backend/` (FastAPI, Pydantic v2, pytest).
- New frontend under `app/frontend/` (React, Vite, Tailwind, Vitest).
- Operability endpoints consumed by the Operate station's SRE Agent.

## Out of scope
A persistent database, authentication, multi-user/sharing, due dates, labels, drag-and-drop ordering, and pagination are out of scope.
