# Tasks

## 1. Backend API
- [ ] Add `Priority` enum and `PRIORITY_RANK` to `app/backend/app/models.py`.
- [ ] Add `priority` to `Todo`, `TodoCreate`, and `TodoUpdate`.
- [ ] Add `migrate_priorities()` to convert seeded legacy dicts to `Todo` objects with `Priority.medium`.
- [ ] Add optional `sort` query support to `GET /todos` with `created` as default and `priority` as high-to-low sorting.

## 2. Frontend UI
- [ ] Add priority to the TypeScript TODO type.
- [ ] Add `PrioritySelect` for low/medium/high selection with `medium` as the default.
- [ ] Update add and edit flows to send priority to the API.
- [ ] Render a priority badge for each TODO.
- [ ] Add a sort toggle that requests `GET /todos?sort=priority`.

## 3. Verification
- [ ] Backend tests prove default priority, seeded migration, PATCH priority update, and high-to-low sorting.
- [ ] Frontend tests prove selection default, submitted priority, badge rendering, and sort toggle behavior.
- [ ] Manual smoke test creates low, medium, and high TODOs and verifies the sorted UI order is high, medium, low.
