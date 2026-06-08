# TODOs specification delta

## ADDED Requirements

### Requirement: The API exposes TODO items
The backend MUST expose a REST API to list, create, update, and delete TODO items. Each TODO MUST have an `id`, `title`, `completed` flag, `priority`, and `created_at` timestamp.

#### Scenario: List returns seeded items
- **GIVEN** the app has started with its seeded store
- **WHEN** the client requests `GET /todos`
- **THEN** the response is a `200` list of seeded TODO items in created order

#### Scenario: Create returns a new item
- **GIVEN** a client posts a TODO with a title
- **WHEN** `POST /todos` succeeds
- **THEN** the response is `201` with a TODO whose `priority` defaults to `medium`

#### Scenario: Update changes a field
- **GIVEN** an existing TODO
- **WHEN** the client patches `{"completed": true}`
- **THEN** the response is `200` with `completed` set to `true`

#### Scenario: Delete removes an item
- **GIVEN** an existing TODO
- **WHEN** the client calls `DELETE /todos/{id}`
- **THEN** the response is `204` and the item no longer appears in `GET /todos`

#### Scenario: Missing item returns 404
- **GIVEN** an id that does not exist
- **WHEN** the client patches or deletes it
- **THEN** the response is `404`

### Requirement: TODO items expose priority
TODO items MUST expose a `priority` of `low`, `medium`, or `high`, and the list endpoint MUST support `sort=priority`.

#### Scenario: Priority sort returns high to low
- **GIVEN** TODOs with priorities `low`, `high`, and `medium`
- **WHEN** the client requests `GET /todos?sort=priority`
- **THEN** the response order is `high`, then `medium`, then `low`

#### Scenario: Seeded legacy item defaults to medium
- **GIVEN** a seeded legacy item without `priority`
- **WHEN** `migrate_priorities()` runs at startup
- **THEN** the item appears with `priority` set to `medium`

### Requirement: The app exposes operability endpoints
The backend MUST expose `GET /health` and `GET /version`.

#### Scenario: Health is ok
- **WHEN** the client requests `GET /health`
- **THEN** the response is `200 {"status":"ok"}`

#### Scenario: Version reports the build
- **WHEN** the client requests `GET /version`
- **THEN** the response includes `version` and `commit` reflecting the deployed `BUILD_SHA`
