---
name: "doc-freshness-audit"
description: "Cross-check README and docs against current code paths, API routes, scripts, and lab materials, writing a claim table report."
domain: "documentation"
confidence: "high"
source: "manual"
---

## Context

Apply this skill when code changes may have made docs stale. Copilot audits the docs
against the code and writes the report to `docs/doc-freshness-audit.md`. Trigger it
conversationally, e.g.:

> Use the doc-freshness-audit skill to check the labs against the current code.

This is a knowledge pattern, not a CLI command.

## Patterns

- Stay self-contained — use only repository files. Do not contact external systems. Do
  not rewrite docs during the audit unless explicitly asked afterward.
- Treat commands, file paths, API routes, model IDs, and lab promises as claims that
  must match the code.

Concrete steps:

1. Inventory docs: `README.md`, `prerequisites.md`, `docs/**`, `labs/**`.
2. Inventory code facts:
   - Backend routes in `app/backend/app/main.py`: `/health`, `/version`, `/todos`.
   - Backend models in `app/backend/app/models.py`: `Todo`, `TodoCreate`, `TodoUpdate`, `Priority`.
   - Frontend files in `app/frontend/src`: `api.ts`, `types.ts`, `App.tsx`, components.
   - Scripts in `scripts/`: `preflight`, `deploy`, `reset`, `destroy` — each with `.sh` (macOS/Linux) and `.ps1` (Windows) variants that should stay in sync.
   - Workflows under `.github/workflows/`.
   - Copilot skills under `.copilot/skills/`, and any Squad config under `.squad/`
     (model IDs in `.squad/config.json`, roles in `.squad/team.md`).
3. Extract documentation claims about setup/test commands, API paths and fields,
   priority values (`low`, `medium`, `high`), model IDs, and Azure resources used by
   Operate.
4. Compare each claim to the code inventory.
5. Classify each finding: `Fresh`, `Stale`, `Missing`, or `Unverified` (live product
   surface not checkable locally).
6. Write `docs/doc-freshness-audit.md` with the format below.
7. End with a prioritized fix list of at most five items.

## Examples

```markdown
# Documentation freshness audit

Date: 2026-06-08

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

## Anti-Patterns

- Rewriting docs during the audit (report first).
- Findings that name only the doc or only the code, not both.
- Confusing a live product surface (`Unverified`) with a local fact.

## Done criteria

- The report exists at `docs/doc-freshness-audit.md` with Summary, Claim table, and Priority fixes.
- Every stale/missing finding names both the doc source and the code source.
- Local facts are distinguished from live product surfaces.
