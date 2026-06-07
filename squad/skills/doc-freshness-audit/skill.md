---
name: doc-freshness-audit
description: Cross-check README and docs against current code paths, API routes, scripts, and lab materials.
---

# doc-freshness-audit

## Purpose

Find stale or misleading workshop documentation before participants hit it. The Docs role leads the audit, with Backend, Frontend, DevOps, and Reviewer contributing code-specific checks.

## Inputs

- `README.md`
- `prerequisites.md`
- `docs/**/*.md`
- `labs/**/*.md`
- Current backend, frontend, scripts, infra, and workflow files

## Instructions

- Stay self-contained. Use only repository files.
- Do not contact external systems.
- Do not rewrite docs during the audit unless the user explicitly asks for fixes after the report.
- Treat commands, file paths, API routes, model names, and lab promises as claims that must match the code.
- Write the audit report to `docs/doc-freshness-audit.md`.

## Concrete steps

1. Inventory documentation files:
   - `README.md`
   - `prerequisites.md`
   - Markdown files under `docs/`
   - Markdown files under `labs/`
2. Inventory code facts:
   - Backend routes in `app/backend/app/main.py`: `/health`, `/version`, and `/todos`.
   - Backend models in `app/backend/app/models.py`: `Todo`, `TodoCreate`, `TodoUpdate`, and `Priority`.
   - Frontend files in `app/frontend/src`: `api.ts`, `types.ts`, `App.tsx`, and components.
   - Scripts in `scripts/`: `preflight.sh`, `deploy.sh`, `reset.sh`, and `destroy.sh`.
   - Workflows under `.github/workflows/`.
3. Extract documentation claims about:
   - Setup commands.
   - Test commands.
   - API paths and request fields.
   - Priority values: `low`, `medium`, and `high`.
   - Model tiers: `MAI-Code-1-Flash`, `Codex`, and `Claude Opus`.
   - Azure resources used by the Operate section.
4. Compare each claim to the code inventory.
5. Classify each finding as:
   - `Fresh`: docs match code.
   - `Stale`: docs contradict code.
   - `Missing`: code exists but docs omit a participant-relevant detail.
   - `Unverified`: docs mention a live product surface that cannot be checked locally.
6. Write `docs/doc-freshness-audit.md` with the report format below.
7. End with a prioritized fix list limited to five items.

## Report format

```markdown
# Documentation freshness audit

Date: 2026-06-07

## Summary

- Fresh claims:
- Stale claims:
- Missing claims:
- Unverified claims:

## Claim table

| Area | Documentation claim | Source file | Code check | Status | Recommended fix |
|---|---|---|---|---|---|
| Backend API | `/todos?sort=priority` is supported | labs/02-implement/README.md | app/backend/app/main.py | Fresh | None |

## Priority fixes

1. Fix the highest-impact stale or missing claim first.
```

When generating the real report, fill every count and row with findings from the current repo.

## Done criteria

- The report exists at `docs/doc-freshness-audit.md`.
- The report includes Summary, Claim table, and Priority fixes.
- Every stale or missing finding names both the doc source and the code source.
- The report distinguishes local facts from live product surfaces.
