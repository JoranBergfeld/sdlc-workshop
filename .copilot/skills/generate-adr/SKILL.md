---
name: "generate-adr"
description: "Generate a numbered architecture decision record in docs/adrs/NNN-title.md from a decision prompt."
domain: "documentation"
confidence: "high"
source: "manual"
---

## Context

Apply this skill when the team makes an architectural decision worth preserving. Trigger it conversationally, e.g.:

> Use the generate-adr skill to record: use the existing `DELETE /todos/{todo_id}` endpoint for bulk delete by issuing one request per selected item from the frontend.

It writes one ADR under `docs/adrs/` using `docs/adrs/NNN-title.md`. This is a knowledge pattern, not a CLI command.

## Patterns

- Stay self-contained — use only repository files and the user's decision prompt. Do not contact external systems.
- Create `docs/adrs/` when it does not exist. Number ADRs with three digits, starting at `001`.
- Slug the title in lowercase with hyphens. Keep the ADR readable in two minutes.
- Use concrete consequences, not generic pros and cons. Include at least two alternatives.

Concrete steps:

1. Read the decision prompt and identify the title.
2. Inspect `docs/adrs/` for files named with three leading digits.
3. Choose the next number (highest + 1, or `001`).
4. Create `docs/adrs/NNN-slugified-title.md`.
5. Write the ADR with the section order below.
6. Include validation notes explaining how the decision is checked in this repo.
7. Report the created path and a one-sentence summary.

## Examples

```markdown
# ADR 001: Use FastAPI for the workshop API

Date: 2026-06-08
Status: Proposed

## Context
The workshop needs a small API with typed models, quick local tests, and a clear
contract connecting planning, implementation, and operations.

## Decision
Use FastAPI with Pydantic v2 for the backend API.

## Consequences
- Participants can inspect typed models and generated OpenAPI output.
- Backend tests can use FastAPI TestClient without a running server.
- The workshop stays focused on agentic SDLC patterns, not framework setup.

## Alternatives considered
- Flask: simpler surface, weaker typed-model story for this workshop.
- Node/Express: familiar, but less aligned with the Pydantic contract in the spec.

## Validation
- `cd app/backend && uv run pytest` passes.
- README and lab docs describe FastAPI as the backend framework.
```

## Anti-Patterns

- Skipping alternatives or consequences.
- Non-numbered filenames, or numbering that collides with existing ADRs.
- Generic pros/cons instead of repo-specific consequences.

## Done criteria

- One ADR exists under `docs/adrs/` with a three-digit, hyphenated filename.
- It includes Context, Decision, Consequences, Alternatives considered, and Validation.
- It can be reviewed without reading the original chat.
