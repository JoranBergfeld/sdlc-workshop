# Work Routing

How the coordinator decides who handles what. Path globs are matched against the
files a request touches; named requests ("Vader, …") route directly.

## Routing Table

| Work Type | Paths | Route To | Examples |
|-----------|-------|----------|----------|
| Backend / API | `app/backend/**` | vader | Models, store, routes, `/health`, `/version`, `/todos`, priority sorting |
| Frontend / UI | `app/frontend/**` | luke | React components, `api.ts`, `types.ts`, sort toggle, selection state |
| Tests | `app/backend/tests/**`, `app/frontend/src/**/__tests__/**` | chewie | Failing-first pytest and Vitest, regression tests |
| Infra / CI / deploy | `infra/**`, `scripts/**`, `.github/workflows/**`, `Dockerfile`, `Makefile` | r2d2 | Bicep, deploy/reset, BUILD_SHA wiring |
| Docs / labs | `README.md`, `docs/**`, `labs/**`, `prerequisites.md` | threepio | Participant-facing prose, copy-pasteable steps |
| Architecture / scope | `specs/**`, cross-cutting | yoda | Plan→Implement→Operate through-line, ADRs, where work belongs |
| Code review | any diff before merge | mace | Contract alignment, correctness, workshop clarity |
| Security review | `.github/workflows/**`, RBAC/secrets guidance | boba | Least privilege, secret-safety, GHAS/MDASH pointers |
| Session logging | `.squad/decisions/**`, `.squad/agents/*/history.md` | scribe | Automatic — never needs routing |

## Rules

1. **Quick facts → coordinator answers directly.** Don't spawn an agent for "what port does the backend use?"
2. **"Team, …" → fan-out.** Spawn all relevant agents in parallel (`mode: background`). See `.squad/ceremonies.md` for the design-review that runs first.
3. **Tests run alongside implementation.** When a feature is being built, spawn `chewie` to write failing-first cases from the spec at the same time as `vader`/`luke`.
4. **Mace is a gate, not a style cop.** Every code change passes `mace` before it is considered done; on rejection a different agent revises.
5. **When two agents could handle it,** pick the one whose domain is the primary concern (data shape → vader; rendering → luke).
6. **Boba is advisory here.** It reviews scopes and secrets but does not block the core labs; deep security incidents are out of scope.

## Issue Routing

| Label | Action | Who |
|-------|--------|-----|
| `squad` | Triage: analyze the issue, assign a `squad:{member}` label | yoda |
| `squad:{name}` | Pick up the issue and complete the work | named member |
