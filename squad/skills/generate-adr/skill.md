---
name: generate-adr
description: Generate a numbered architecture decision record in docs/adrs/NNN-title.md from a decision prompt.
---

# generate-adr

## Purpose

Capture workshop architecture decisions in a durable, reviewable format. The skill writes one ADR file under `docs/adrs/` using the path pattern `docs/adrs/NNN-title.md`.

## Inputs

- Decision prompt from the user.
- Optional status: `Proposed`, `Accepted`, or `Superseded`. Default to `Proposed`.
- Current files under `docs/adrs/`, when they exist.

## Instructions

- Stay self-contained. Use only repository files and the user's decision prompt.
- Do not contact external systems.
- Create `docs/adrs/` when it does not exist.
- Number ADRs with three digits. If no ADRs exist, start with `001`.
- Slug the decision title in lowercase with hyphens.
- Keep the ADR concise enough for workshop participants to read in two minutes.
- Use concrete consequences, not generic pros and cons.

## Concrete steps

1. Read the decision prompt and identify the decision title.
2. Inspect `docs/adrs/` for existing files named with three leading digits.
3. Choose the next number by adding one to the highest existing number, or use `001` when none exist.
4. Create the filename with the next number and slugified title, such as `docs/adrs/001-use-fastapi-for-workshop-api.md`.
5. Write the ADR with the required sections in the order shown below.
6. Include at least two alternatives considered.
7. Include validation notes that explain how the decision will be checked in this repo.
8. Report the created path and one-sentence summary.

## ADR file format

Use this exact section order:

```markdown
# ADR 001: Use FastAPI for the workshop API

Date: 2026-06-07
Status: Proposed

## Context

The workshop needs a small API with typed request and response models, quick local tests, and a clear contract that connects planning, implementation, and operations.

## Decision

Use FastAPI with Pydantic v2 for the backend API.

## Consequences

- Participants can inspect typed models and generated OpenAPI output.
- Backend tests can use FastAPI TestClient without a running server.
- The workshop stays focused on agentic SDLC patterns rather than framework setup.

## Alternatives considered

- Flask: simpler surface area, but weaker typed-model story for this workshop.
- Node/Express: familiar to many frontend engineers, but less aligned with the Pydantic contract used in the spec.

## Validation

- `cd app/backend && uv run pytest` passes.
- README and lab docs describe FastAPI as the backend framework.
```

When invoked for a different decision, keep the same section order and replace the example decision details with the user's decision.

## Done criteria

- One ADR file exists under `docs/adrs/`.
- The filename uses three digits and a hyphenated title.
- The ADR includes Context, Decision, Consequences, Alternatives considered, and Validation.
- The created ADR can be reviewed without reading the original chat.
