---
name: "codebase-onboarding-tour"
description: "Produce a guided tour of the workshop repo through four lenses — architecture, backend, frontend, and operations."
domain: "onboarding"
confidence: "high"
source: "manual"
---

## Context

Apply this skill when someone joins the repo or needs to find the right starting point.
Copilot walks the repo through four lenses: **architecture** (the overall shape),
**backend** (the FastAPI service), **frontend** (the React app), and **operations**
(the deployment seams). Trigger it conversationally, e.g.:

> Use the codebase-onboarding-tour skill to orient me in this repo.

It writes the tour to `docs/codebase-onboarding-tour.md`. This is a knowledge pattern,
not a CLI command.

## Patterns

- Stay self-contained — use only repository files. Do not modify application code or
  contact external systems.
- Keep it practical: name the first file to open for each common task.
- Include one short exercise at the end.

Concrete steps:

1. Read the top-level repository layout.
2. Identify the core learning path: Plan artifacts under `specs/`; Implement artifacts
   under `.squad/` and `labs/02-implement/`; Operate artifacts under `infra/`,
   `scripts/`, and `.github/workflows/`.
3. Architecture lens: summarize the through-line from Plan to Implement to Operate.
4. Backend lens: explain `app/backend/app/main.py`, `models.py`, `store.py`, and `tests/`.
5. Frontend lens: explain `app/frontend/src/App.tsx`, `api.ts`, `types.ts`,
   `components/`, and `__tests__/`.
6. Operations lens: explain `app/backend/Dockerfile`, `infra/main.bicep`,
   `scripts/preflight.{sh,ps1}`, `scripts/deploy.{sh,ps1}`, and `.github/workflows/`.
7. Write a `Where to start` table for common goals: extend the app (e.g. bulk delete),
   fix the broken priority handler, update docs, deploy or reset the app.
8. Add a five-question self-check quiz with answers.

## Examples

```markdown
# Codebase onboarding tour

## 1. The workshop story
Architecture: how Plan, Implement, and Operate connect in this repo.

## 2. Start here
| Goal | First file to open | Why |
|---|---|---|
| Extend the app (bulk delete) | specs/plan-agent.md | Source spec for the app |

## 3. Backend tour
Backend: routes, models, store, tests, and version endpoint.

## 4. Frontend tour
Frontend: API client, types, components, tests, and sort UI.

## 5. Skills tour
How `.copilot/skills/<name>/SKILL.md` skills support the Implement lab.

## 6. Operate tour
Operations: Docker, Bicep, scripts, workflows, and incident reset points.

## 7. Self-check
Five questions and answers that prove the participant can navigate the repo.
```

## Anti-Patterns

- A tour that lists files without saying which one to open first for a goal.
- Missing one of the architecture/backend/frontend/operations lenses.
- Modifying code while "touring".

## Done criteria

- The tour exists at `docs/codebase-onboarding-tour.md`.
- It names the first file to open for at least four common goals.
- The architecture, backend, frontend, and operations lenses all appear.
- The self-check has five questions and five answers.
