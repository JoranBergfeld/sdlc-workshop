---
name: squad-standup
description: Run a short multi-role Squad standup where each role reports last task, next task, blockers, and live memory observations.
---

# squad-standup

## Purpose

Coordinate the eight workshop roles before implementation work begins. The skill produces a concise standup that shows why Squad is different from a single-agent chat: Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security each speak from their own responsibilities.

## Inputs

- Optional focus string, such as `priority field implementation`, `bulk delete`, or `broken priority handler`.
- Current repository state.
- Live memory created during this workshop session. Do not assume pre-seeded memories exist.

## Instructions

- Stay self-contained. Use only repository files, the current conversation, and live memory available in the local Squad environment.
- Do not modify files.
- Do not contact external systems.
- If memory is empty, say `No live workshop memory yet` rather than inventing history.
- Keep each role to one short paragraph or one table row.
- End with a concrete action list that participants can use immediately.

## Concrete steps

1. Identify the focus. If no focus was provided, use `current implementation work`.
2. Inspect the current repo state at a high level: branch name, changed files, and the obvious next lab artifact.
3. Ask each role for four fields:
   - Last task: what this role most recently completed or reviewed.
   - Next task: what this role recommends doing next for the focus.
   - Blockers: missing information, failing checks, unclear ownership, or `None`.
   - Memory note: one relevant live memory, or `No live workshop memory yet`.
4. Combine the role updates into one table with the columns `Role`, `Last task`, `Next task`, `Blockers`, and `Memory note`.
5. Summarize cross-role risks in three bullets or fewer.
6. Produce a final `Next 15 minutes` checklist with three to five actions.

## Output format

Start with:

`## Squad standup: focus`

Then print:

- One sentence naming the branch and changed-file count if known.
- A markdown table with all eight roles.
- `### Cross-role risks` with up to three bullets.
- `### Next 15 minutes` with a checkbox checklist.

Example role row:

`| Backend | Reviewed priority API contract | Add failing pytest for priority sorting | None | Priority sorts high to low |`

## Done criteria

- All eight roles appear exactly once.
- Every role has Last task, Next task, Blockers, and Memory note content.
- The standup is useful when memory is empty and when memory has grown during the live walkthrough.
- The output contains no invented completed work.
