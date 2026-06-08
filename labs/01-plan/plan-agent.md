# Plan Agent Lab: Spec the TODO App

Tested on: 2026-06-07
Pinned tool versions: the release owner records the Copilot CLI and VS Code Plan Agent version pins from `prerequisites.md` before delivery.

## Description
Plan Agent is the conversational planning capability in GitHub Copilot CLI and VS Code. For this lab, it produces a Markdown reference spec for the **whole workshop TODO app** — the FastAPI + React task manager that the rest of the workshop builds on — saved as `specs/plan-agent.md`.

## How to use it
From a terminal:

```bash
cd /home/jbergfeld/vcs/sdlc-workshop
copilot
/plan
```

Use this prompt:

```text
Plan a small full-stack TODO app to use as a workshop running example. Backend: Python FastAPI with Pydantic v2 and an in-memory store seeded at startup. Each TODO has id, title, completed, priority (low/medium/high, default medium), and created_at. Expose a REST API: GET /health, GET /version (returns the build SHA), GET /todos with sort=created (default) and sort=priority (high-to-low), POST /todos, PATCH /todos/{id}, DELETE /todos/{id}, with 404 handling. Seeded legacy items without a priority migrate to medium. Frontend: React + TypeScript + Vite + Tailwind to list, add (with priority), complete, delete, and sort TODOs, and show the build version. Include goal, users/scope, acceptance criteria, backend API contract, data model, frontend components, operability, and out-of-scope items.
```

Save the accepted output:

```bash
mkdir -p specs
cat > specs/plan-agent.md
```

Paste the accepted Markdown spec, then press Ctrl+D.

Check the saved spec:

```bash
grep -q "sort=priority" specs/plan-agent.md
grep -q "GET /version" specs/plan-agent.md
grep -q "migrate_priorities()" specs/plan-agent.md
grep -q "## Out of scope" specs/plan-agent.md
```

## When to consider it
- Consider Plan Agent when you need the fastest path from idea to usable Markdown spec.
- Consider Plan Agent when your environment already has Copilot but blocks installing additional planning tools.
- Consider Plan Agent for early drafting, small projects, and workshops where conversation matters more than strict file conventions.
- Avoid using Plan Agent alone when the team requires versioned change proposals, formal phase gates, or repeatable spec validation.
