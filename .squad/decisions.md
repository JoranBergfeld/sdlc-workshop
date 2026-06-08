# Squad Decisions

> This file is seeded almost empty on purpose. The Implement lab demonstrates memory
> *growing live* — you add a decision during the lab and watch the next interaction
> use it. Do not pre-seed workshop-specific facts here.

## Active Decisions

| Date | Decision | Owner | Rationale |
|------|----------|-------|-----------|
| 2026-06-08 | The API contract (`/health`, `/version`, `/todos`) is the source of truth shared by Plan, Implement, and Operate. | yoda | Keeps the three sections connected through one stable interface. |

## Governance

- Meaningful changes are reviewed by `mace` before they are considered done.
- Architectural decisions worth keeping are captured here (or as an ADR via the `generate-adr` skill).
- Keep history focused on work; keep decisions focused on direction.
