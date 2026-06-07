# Priority Feature Constitution

## Principle 1: Workshop scope first
The feature must remain a small TODO-app exercise that can be understood in one lab session. The implementation must not add persistence, authentication, or unrelated product concepts.

## Principle 2: API contract is authoritative
Backend Pydantic models define the canonical `priority` values: `low`, `medium`, and `high`. Frontend types and tests must match that API contract.

## Principle 3: Existing seeded data must keep working
Seeded legacy items without `priority` must be converted by `migrate_priorities()` and must appear as `medium`.

## Principle 4: User-visible behavior drives acceptance
Users must be able to choose priority, see priority, and sort TODOs high-to-low from the UI.

## Principle 5: Tests prove the contract
Backend and frontend tests must prove default priority, explicit priority, priority update, seeded migration, and high-to-low sorting.
