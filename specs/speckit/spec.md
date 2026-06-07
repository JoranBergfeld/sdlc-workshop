# Feature Specification: TODO Priority Field

## User story
As a TODO app user, I want to mark each item as low, medium, or high priority so I can focus on the most important work first.

## Functional requirements
- The system MUST support priority values `low`, `medium`, and `high`.
- The system MUST default new TODOs to `medium` when priority is omitted.
- The system MUST migrate seeded legacy items without priority to `medium`.
- The system MUST allow priority changes through `PATCH /todos/{todo_id}`.
- The system MUST support `GET /todos?sort=priority` sorted high-to-low.
- The UI MUST let users choose priority when adding a TODO.
- The UI MUST display each TODO's priority.
- The UI MUST provide a priority sort control.

## Acceptance scenarios
- Given I create a TODO without choosing priority, when it is saved, then it appears with priority `medium`.
- Given I create TODOs with `low`, `medium`, and `high`, when I sort by priority, then the high-priority TODO appears first and the low-priority TODO appears last.
- Given seeded items were created before the priority feature, when the app starts, then those items appear as `medium`.

## Non-goals
Database migrations, custom priority values, due dates, labels, authentication, sharing, and drag-and-drop ordering are not part of this feature.
