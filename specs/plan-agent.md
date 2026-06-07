# Priority Field Feature Spec (Plan Agent Reference)

## Goal
Add a `priority` field to TODO items with allowed values `low`, `medium`, and `high`; make TODOs sortable in the UI from high to low; and apply the default `medium` priority to existing seeded items.

## Acceptance
- Every TODO returned by `GET /todos` includes `priority`.
- `POST /todos` accepts an optional `priority`; when omitted, the API stores `medium`.
- `PATCH /todos/{todo_id}` accepts `priority` so users can change an item's priority.
- `GET /todos?sort=priority` returns items ordered `high`, then `medium`, then `low`, with existing created/insertion order preserved inside the same priority rank.
- The React UI lets users choose priority while adding a TODO, displays the priority on each TODO, and provides a sort control for high-to-low priority order.
- Seeded legacy items without a `priority` key appear as `medium` after migration.

## Frontend changes
- Add `priority: "low" | "medium" | "high"` to the TODO TypeScript type.
- Add `src/components/PrioritySelect.tsx` for the low/medium/high selector, defaulting to `medium`.
- Update `src/components/AddTodoForm.tsx` to submit the selected priority with the title.
- Update `src/components/TodoItem.tsx` to render a visible priority badge.
- Add `src/components/SortToggle.tsx` so users can request high-to-low priority sorting.
- Update `src/api.ts` so list calls can send `sort=priority`.

## Backend changes
- Add a Pydantic v2 `Priority` enum with values `low`, `medium`, and `high`.
- Add `priority: Priority = Priority.medium` to `Todo` and `TodoCreate`.
- Add `priority: Priority | None = None` to `TodoUpdate`.
- Add `PRIORITY_RANK = {"high": 0, "medium": 1, "low": 2}`.
- Extend `GET /todos` with optional query parameter `sort`; supported values are `created` and `priority`.
- Keep `created` as the default list order and use priority rank plus created/insertion order for `sort=priority`.

## API contract additions
- `GET /todos?sort=priority` returns `200 list[Todo]` sorted high to low.
- `POST /todos` accepts `{"title": string, "priority": "low" | "medium" | "high"}` and returns `201 Todo`.
- `PATCH /todos/{todo_id}` accepts partial updates including `priority`.
- Invalid priority values are rejected by Pydantic validation.

## Data and migration note
There is no database migration because the workshop app uses an in-memory store. `seed()` creates three legacy dict items without `priority`, and `migrate_priorities()` converts them to `Todo` objects with `Priority.medium`.

## Sort behavior
Priority sort is high-to-low: `high` first, `medium` second, `low` third. Items with the same priority keep their created/insertion order so sorting is predictable.

## Out of scope
- Persistent database schema changes
- Due dates, labels, comments, sharing, or custom priority values
- Authentication or per-user TODO lists
- Drag-and-drop ordering
