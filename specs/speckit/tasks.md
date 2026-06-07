# Tasks: TODO Priority Field

## Phase 1: Backend contract and store
- [ ] T001 Add backend tests for default priority, explicit priority, PATCH priority update, seeded migration, and priority sorting.
- [ ] T002 Add `Priority`, `PRIORITY_RANK`, and priority fields to Pydantic models.
- [ ] T003 Implement `migrate_priorities()` so seeded legacy items become `Priority.medium`.
- [ ] T004 Implement `GET /todos?sort=priority` high-to-low sorting.

## Phase 2: Frontend behavior
- [ ] T005 Add frontend tests for default selector value, submitted priority, priority badge rendering, and priority sort request.
- [ ] T006 Add priority to frontend types and API helpers.
- [ ] T007 Add `PrioritySelect` and wire it into `AddTodoForm`.
- [ ] T008 Render priority in `TodoItem`.
- [ ] T009 Add `SortToggle` to request priority sorting.

## Phase 3: End-to-end verification
- [ ] T010 Run backend pytest for TODO behavior.
- [ ] T011 Run frontend Vitest tests for TODO UI behavior.
- [ ] T012 Manually create low, medium, and high TODOs and verify the sorted UI order is high, medium, low.
