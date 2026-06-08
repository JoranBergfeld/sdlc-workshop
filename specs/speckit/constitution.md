# TODO App Constitution

## Principle 1: Workshop scope first
The app is a teaching running example. It must stay a small TODO app understandable in one session — no persistence layer, authentication, or unrelated product concepts.

## Principle 2: API contract is authoritative
Backend Pydantic v2 models define the canonical contract: fields, priority values, and status codes. Frontend types and tests must match the API contract.

## Principle 3: In-memory store, seeded and resettable
The app uses a seeded in-memory store. Seeded legacy items without `priority` are migrated to `medium`. Data resetting on restart is an accepted trade-off.

## Principle 4: Operability is built in
The app exposes `GET /health` and `GET /version` (returning `BUILD_SHA`) so the Operate station can correlate the running deployment with a commit.

## Principle 5: Tests prove the contract
Backend (pytest) and frontend (Vitest) tests must prove CRUD behavior, default priority, seeded migration, and priority sorting.
