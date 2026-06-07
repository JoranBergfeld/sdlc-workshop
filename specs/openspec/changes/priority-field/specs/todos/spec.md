# TODOs specification delta

## ADDED Requirements

### Requirement: TODO items expose priority
TODO items MUST expose a `priority` field with value `low`, `medium`, or `high`.

#### Scenario: New item defaults to medium
- **GIVEN** a client posts a TODO with only a title
- **WHEN** `POST /todos` succeeds
- **THEN** the returned TODO has `priority` set to `medium`

#### Scenario: New item accepts explicit priority
- **GIVEN** a client posts a TODO with title and `priority` set to `high`
- **WHEN** `POST /todos` succeeds
- **THEN** the returned TODO has `priority` set to `high`

#### Scenario: Existing seeded item is migrated
- **GIVEN** the in-memory store contains a seeded legacy item without `priority`
- **WHEN** `migrate_priorities()` runs
- **THEN** the item is returned as a TODO with `priority` set to `medium`

### Requirement: TODO priority can be updated
A client MUST be able to update priority through `PATCH /todos/{todo_id}`.

#### Scenario: Priority is patched
- **GIVEN** an existing TODO with `priority` set to `medium`
- **WHEN** the client patches `{"priority": "low"}`
- **THEN** the response has `priority` set to `low`

## MODIFIED Requirements

### Requirement: TODO list supports priority sorting
The TODO list endpoint MUST support `sort=priority` in addition to the default created/insertion order.

#### Scenario: Priority sort returns high to low
- **GIVEN** TODOs exist with priorities `low`, `high`, and `medium`
- **WHEN** the client requests `GET /todos?sort=priority`
- **THEN** the response order is `high`, then `medium`, then `low`

#### Scenario: Default list keeps created order
- **GIVEN** TODOs exist in created/insertion order
- **WHEN** the client requests `GET /todos`
- **THEN** the response keeps created/insertion order
