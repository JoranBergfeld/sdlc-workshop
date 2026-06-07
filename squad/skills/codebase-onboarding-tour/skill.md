---
name: codebase-onboarding-tour
description: Produce a guided tour of the workshop repo with Architect, Backend, and Frontend perspectives.
---

# codebase-onboarding-tour

## Purpose

Help participants quickly understand where to work in the reference repo. The Architect explains the overall shape, Backend explains the FastAPI service, Frontend explains the React app, and DevOps points to deployment seams.

## Inputs

- Current repository tree.
- `docs/plan.md` when present.
- Backend files under `app/backend/`.
- Frontend files under `app/frontend/`.
- Squad, lab, infra, and script folders.

## Instructions

- Stay self-contained. Use only repository files.
- Do not contact external systems.
- Do not modify application code.
- Write the tour to `docs/codebase-onboarding-tour.md`.
- Keep the tour practical: name the first file to open for each common task.
- Include one short exercise at the end so participants can test their understanding.

## Concrete steps

1. Read the top-level repository layout.
2. Identify the core learning path:
   - Plan artifacts under `specs/`.
   - Implement artifacts under `squad/` and `labs/02-implement/`.
   - Operate artifacts under `infra/`, `scripts/`, and `.github/workflows/`.
3. Have the Architect summarize the through-line from Plan to Implement to Operate.
4. Have the Backend role explain:
   - `app/backend/app/main.py`
   - `app/backend/app/models.py`
   - `app/backend/app/store.py`
   - `app/backend/tests/`
5. Have the Frontend role explain:
   - `app/frontend/src/App.tsx`
   - `app/frontend/src/api.ts`
   - `app/frontend/src/types.ts`
   - `app/frontend/src/components/`
   - `app/frontend/src/__tests__/`
6. Have the DevOps role explain:
   - `app/backend/Dockerfile`
   - `infra/main.bicep`
   - `scripts/preflight.sh`
   - `scripts/deploy.sh`
   - `.github/workflows/`
7. Write a `Where to start` table for common participant goals:
   - Implement priority feature.
   - Add bulk delete.
   - Fix the broken priority handler.
   - Update docs.
   - Deploy or reset the app.
8. Add a five-question self-check quiz with answers.

## Tour format

```markdown
# Codebase onboarding tour

## 1. The workshop story

Architect: how Plan, Implement, and Operate connect in this repo.

## 2. Start here

| Goal | First file to open | Why |
|---|---|---|
| Implement priority feature | specs/plan-agent.md | Source spec for the feature |

## 3. Backend tour

Backend: routes, models, store, tests, and version endpoint.

## 4. Frontend tour

Frontend: API client, types, components, tests, and sort UI.

## 5. Squad and skills tour

How squad.yaml and squad/skills support the Implement lab.

## 6. Operate tour

DevOps: Docker, Bicep, scripts, workflows, and incident reset points.

## 7. Self-check

Questions and answers that prove the participant can navigate the repo.
```

When generating the real tour, replace each role prompt line with concrete explanations from the current files.

## Done criteria

- The tour exists at `docs/codebase-onboarding-tour.md`.
- The tour names the first file to open for at least five common goals.
- Backend, Frontend, Architect, and DevOps perspectives are all present.
- The self-check has five questions and five answers.
