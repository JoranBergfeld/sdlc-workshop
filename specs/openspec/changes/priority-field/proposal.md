# Add TODO priority field

## Why
The workshop needs a small feature that crosses the API, UI, tests, and seed-data shape so participants can compare planning approaches. Priority is intentionally limited to `low`, `medium`, and `high` to keep the feature focused.

## What changes
- Add a `priority` field to TODO items with values `low`, `medium`, and `high`.
- Default new TODOs to `medium` when no priority is provided.
- Migrate existing seeded legacy items without `priority` to `medium` through `migrate_priorities()`.
- Add `GET /todos?sort=priority` to sort high-to-low using `PRIORITY_RANK`.
- Update the React UI to select, display, and sort by priority.

## Impact
- Backend models change in `app/backend/app/models.py`.
- Backend list behavior changes in `app/backend/app/main.py` and `app/backend/app/store.py`.
- Frontend API and components change under `app/frontend/src/`.
- Tests must cover default priority, update priority, migration of seeded items, and priority sorting.

## Out of scope
Persistent database migrations, custom priorities, due dates, labels, sharing, authentication, and drag-and-drop ordering are out of scope for this change.
