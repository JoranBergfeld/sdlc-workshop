# Tasks

## 1. Backend
- [ ] Define `Priority` enum, `PRIORITY_RANK`, and `Todo` / `TodoCreate` / `TodoUpdate` models.
- [ ] Implement an in-memory store with `seed()`, `migrate_priorities()`, `reset_store()`, and CRUD helpers.
- [ ] Implement `GET /todos` with `created` (default) and `priority` (high-to-low) sorting.
- [ ] Implement `POST` / `PATCH` / `DELETE /todos` with `201` / `200` / `204` and `404` handling.
- [ ] Implement `GET /health` and `GET /version` (returns `BUILD_SHA`).

## 2. Frontend
- [ ] Define `Priority` and `Todo` types and the API client (`getTodos` / `createTodo` / `updateTodo` / `deleteTodo` / `getVersion`).
- [ ] Build `AddTodoForm` with `PrioritySelect`, `TodoList` / `TodoItem`, and `SortToggle`.
- [ ] Show the running build version from `GET /version`.

## 3. Verification
- [ ] Backend tests cover CRUD, default priority, seeded migration, `404`s, and priority sorting.
- [ ] Frontend tests cover add, list rendering, sort toggle, and API behavior.
- [ ] Manual smoke test: create `low` / `medium` / `high` TODOs and confirm priority sort order is high, medium, low.
