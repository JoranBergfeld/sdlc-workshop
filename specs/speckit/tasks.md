# Tasks: SDLC Workshop TODO App

## Phase 1: Backend contract and store
- [ ] T001 Add backend tests for CRUD, default priority, seeded migration, `404`s, and priority sorting.
- [ ] T002 Define `Priority`, `PRIORITY_RANK`, and `Todo` / `TodoCreate` / `TodoUpdate` models.
- [ ] T003 Implement the seeded in-memory store with `migrate_priorities()` and `reset_store()`.
- [ ] T004 Implement `GET /todos` (created default, priority high-to-low) and `POST` / `PATCH` / `DELETE` with `404` handling.
- [ ] T005 Implement `GET /health` and `GET /version` (`BUILD_SHA`).

## Phase 2: Frontend behavior
- [ ] T006 Add frontend tests for add, list rendering, sort toggle, and API behavior.
- [ ] T007 Define `Priority` / `Todo` types and the API client.
- [ ] T008 Build `AddTodoForm` with `PrioritySelect` and wire create.
- [ ] T009 Build `TodoList` / `TodoItem` with complete and delete.
- [ ] T010 Add `SortToggle` and show the build version from `/version`.

## Phase 3: End-to-end verification
- [ ] T011 Run backend pytest.
- [ ] T012 Run frontend Vitest.
- [ ] T013 Manually create `low` / `medium` / `high` TODOs and confirm priority sort order is high, medium, low.
