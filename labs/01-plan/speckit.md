# SpecKit Lab: Spec the TODO App

Tested on: 2026-06-07
Pinned tool versions: the release owner records the SpecKit CLI and slash-command version pins from `prerequisites.md` before delivery.

## Description
SpecKit is an opinionated spec-driven development workflow that moves through phase-gated artifacts: constitution, spec, plan, and tasks. For this lab, those artifacts describe the **whole TODO app** and live in `specs/speckit/`.

## How to use it
Initialize the project:

```bash
cd /home/jbergfeld/vcs/sdlc-workshop
mkdir -p specs/speckit
cd specs/speckit
uvx --from git+https://github.com/github/spec-kit.git specify init . --ai copilot
```

Run the phase-gated workflow in Copilot:

```text
/constitution
/specify Build a small full-stack TODO app as a workshop running example: a FastAPI backend with Pydantic v2 over an in-memory seeded store, and a React + TypeScript frontend. TODO items have id, title, completed, priority (low/medium/high, default medium), and created_at. Expose GET /health, GET /version, GET /todos (sort=created|priority high-to-low), POST/PATCH/DELETE /todos with 404 handling. Seeded legacy items without priority migrate to medium. The UI lists, adds (with priority), completes, deletes, and sorts TODOs and shows the build version.
/plan
/tasks
```

Confirm the artifacts exist:

```bash
ls constitution.md spec.md plan.md tasks.md
```

Compare with the workshop reference in `/home/jbergfeld/vcs/sdlc-workshop/specs/speckit/`.

## When to consider it
- Consider SpecKit when a project is large enough to benefit from explicit phase gates.
- Consider SpecKit when the team wants constitution-style guardrails before requirements are written.
- Consider SpecKit when a repeatable spec-to-plan-to-tasks flow matters more than speed.
- Avoid SpecKit for very small changes where the ceremony would hide the core engineering decision.
