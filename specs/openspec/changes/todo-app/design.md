# Design: TODO app

## Context
The app is the shared running example for a Plan → Implement → Operate workshop. It must be small enough to spec in one lab but realistic enough to surface API contract, data-shape, UI, testing, and operability concerns.

## Decisions
### In-memory store
The app uses a seeded in-memory store, not a database. This keeps the focus off data infrastructure; the accepted trade-off is that data resets on every restart or redeploy.

### Typed contract
Pydantic v2 models own the canonical contract, and the frontend mirrors the same types. `priority` is a string enum (`low`/`medium`/`high`) so the API stays readable.

### Sorting
`GET /todos?sort=priority` uses `PRIORITY_RANK = {"high": 0, "medium": 1, "low": 2}`; ties keep created/insertion order. The default order is `created`.

### Operability
`GET /version` surfaces `BUILD_SHA` so the Operate station can correlate the running deployment with a commit. Azure Monitor telemetry is optional and activates only when a connection string is present.

## Alternatives considered
- A database was rejected to keep the workshop focused on agents, not data infrastructure.
- Numeric priorities were rejected in favor of a readable enum.
- Authentication and multi-user were rejected as out of workshop scope.

## Risks
Frontend and backend types can drift; tests on both sides assert the same `low`/`medium`/`high` contract.
