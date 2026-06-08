# SDLC Workshop TODO App — Specification (Plan Agent Reference)

## Goal
Build the small full-stack TODO application that serves as the running example for the workshop. It is a FastAPI backend and a React frontend backed by an in-memory, seeded store. It is deliberately small but production-shaped: typed models, a REST API, a tested UI, and operability endpoints that the Operate station depends on.

## Users & scope
A single user manages a flat list of TODO items: create, list, complete, re-prioritize, and delete. No accounts, no sharing, and no persistence beyond process memory.

## Acceptance criteria
- The backend exposes a REST API over TODO items (list, create, update, delete).
- Each TODO has an `id`, `title`, `completed` flag, `priority`, and `created_at` timestamp.
- `priority` is one of `low`, `medium`, `high` and defaults to `medium`.
- `GET /todos` supports `created` (default) and `priority` (high-to-low) ordering.
- The store seeds example items at startup and can be reset cleanly.
- The backend exposes `GET /health` and `GET /version` for operability.
- The React UI lists TODOs, adds them with a priority, toggles complete, deletes, and switches sort order; it shows the running build version.
- Backend (pytest) and frontend (Vitest) tests cover the above.

## Backend API contract
- `GET /health` → `200 {"status":"ok"}`
- `GET /version` → `200 {"version": <build-sha>, "commit": <build-sha>}`
- `GET /todos` → `200 [Todo]`; supports `?sort=created` (default) and `?sort=priority` (sorts high-to-low, ties keep created order)
- `POST /todos {title, priority?}` → `201 Todo`; `priority` defaults to `medium`
- `PATCH /todos/{id} {title?, completed?, priority?}` → `200 Todo`; `404` if missing
- `DELETE /todos/{id}` → `204`; `404` if missing

## Data model
- `Priority`: enum `low | medium | high`; `PRIORITY_RANK` = `{high: 0, medium: 1, low: 2}`.
- `Todo`: `id` (uuid hex), `title` (str), `completed` (bool, default false), `priority` (Priority, default medium), `created_at` (UTC datetime).
- `TodoCreate`: `title`, `priority` (default medium).
- `TodoUpdate`: `title?`, `completed?`, `priority?`.
- Store: in-memory list seeded with legacy dict items; `migrate_priorities()` defaults missing `priority` to `medium`; `reset_store()` reseeds.

## Frontend
- `types.ts`: `Priority`, `Todo`.
- `api.ts`: `getTodos(sort)`, `createTodo`, `updateTodo`, `deleteTodo`, `getVersion`.
- Components: `App`, `AddTodoForm`, `PrioritySelect`, `SortToggle`, `TodoItem`, `TodoList`.
- Stack: React + TypeScript + Vite + Tailwind CSS; Vitest + React Testing Library.

## Operability
- `GET /version` returns the `BUILD_SHA` so the Operate station can correlate the running deployment with a commit.
- Optional Azure Monitor telemetry activates when `APPLICATIONINSIGHTS_CONNECTION_STRING` is set.

## Out of scope
A persistent database, authentication, multi-user/sharing, due dates, labels, drag-and-drop ordering, and pagination are out of scope for the workshop app.
