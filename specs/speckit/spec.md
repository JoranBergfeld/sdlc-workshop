# Feature Specification: SDLC Workshop TODO App

## User story
As a user, I want a simple TODO app where I can add tasks, set their priority, complete them, delete them, and sort them, so I can manage a flat list of work.

## Functional requirements
- The system MUST expose a REST API to list, create, update, and delete TODO items.
- Each TODO MUST have `id`, `title`, `completed`, `priority`, and `created_at`.
- The system MUST support priority values `low`, `medium`, and `high`, defaulting to `medium`.
- The system MUST support `GET /todos` with `created` (default) and `priority` (high-to-low) sorting.
- The system MUST migrate seeded legacy items without `priority` to `medium`.
- The system MUST expose `GET /health` and `GET /version`.
- The UI MUST let users add (with priority), list, complete, delete, and sort TODOs, and show the build version.

## Acceptance scenarios
- Given a fresh start, when I open the app, then I see the seeded TODO items.
- Given I add a TODO without choosing priority, when it is saved, then it appears with priority `medium`.
- Given TODOs with `low`, `medium`, and `high`, when I sort by priority, then `high` appears first and `low` last.
- Given the app is deployed, when I call `GET /version`, then it returns the running build SHA.

## Non-goals
A persistent database, authentication, multi-user/sharing, due dates, labels, drag-and-drop ordering, and pagination are not part of this app.
