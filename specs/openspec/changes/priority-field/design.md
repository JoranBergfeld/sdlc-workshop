# Design: TODO priority field

## Context
The app is an in-memory FastAPI and React TODO app used as a workshop running example. The feature must be small enough for a planning lab while still touching frontend, backend, API contract, and data-shape concerns.

## Decisions
### Priority representation
Priority is a string enum with exactly three values: `low`, `medium`, and `high`. The backend owns validation through Pydantic v2, and the frontend mirrors the same union type.

### Default behavior
`medium` is the default for new TODOs and for seeded legacy items. This avoids making users classify every item while still making priority visible.

### Migration behavior
The in-memory store has no database migration. `seed()` intentionally creates legacy dicts without `priority`, and `migrate_priorities()` converts those dicts into `Todo` objects with `Priority.medium`.

### Sorting behavior
`GET /todos?sort=priority` uses `PRIORITY_RANK = {"high": 0, "medium": 1, "low": 2}` so high-priority work appears first. Items with equal rank keep created/insertion order.

## Alternatives considered
- Numeric priorities were rejected because the workshop should teach readable API contracts.
- Custom priority labels were rejected because they add persistence and validation complexity outside the lab goal.
- Database migrations were rejected because the app intentionally uses an in-memory store.

## Risks
The frontend and backend can drift if priority values are duplicated incorrectly. Tests should assert the same low/medium/high values in API payloads and UI behavior.
