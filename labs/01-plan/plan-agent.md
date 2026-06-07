# Plan Agent Lab: Spec the Priority Field

Tested on: 2026-06-07
Pinned tool versions: release owner records the Copilot CLI and VS Code Plan Agent version pins from `prerequisites.md` before delivery.

## Description
Plan Agent is the conversational planning capability in GitHub Copilot CLI and VS Code. For this lab, it produces a Markdown reference spec for the TODO priority feature that can be saved as `specs/plan-agent.md`.

## How to use it
From a terminal:

```bash
cd /home/jbergfeld/vcs/sdlc-workshop
copilot
/plan
```

Use this prompt:

```text
Plan a feature for this FastAPI + React TODO workshop app: add a priority field to TODO items with values low, medium, and high; default new and existing seeded items to medium; support GET /todos?sort=priority sorted high to low; update the React UI so users can choose, see, and sort by priority. Include goal, acceptance criteria, frontend changes, backend API contract additions, data/migration note, sort behavior, and out-of-scope items.
```

Save the accepted output:

```bash
mkdir -p specs
cat > specs/plan-agent.md
```

Paste the accepted Markdown spec, then press Ctrl+D.

Check the saved spec:

```bash
grep -q "GET /todos?sort=priority" specs/plan-agent.md
grep -q "migrate_priorities()" specs/plan-agent.md
grep -q "## Out of scope" specs/plan-agent.md
```

## When to consider it
- Consider Plan Agent when you need the fastest path from idea to usable Markdown spec.
- Consider Plan Agent when your environment already has Copilot but blocks installing additional planning tools.
- Consider Plan Agent for early drafting, small features, and workshops where conversation matters more than strict file conventions.
- Avoid using Plan Agent alone when the team requires versioned change proposals, formal phase gates, or repeatable spec validation.
