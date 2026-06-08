---
name: "status-round"
description: "Run a short status round where Copilot reports last work, next work, blockers, and a live-memory note for each workstream before implementation begins."
domain: "engineering-practice"
confidence: "high"
source: "manual"
---

## Context

Apply this skill when the user asks for a status round, a stand-up-style summary, or
"what should I do next" before implementation work begins. Copilot reports across the
app's **workstreams** — backend, frontend, docs, tests, devops, review — so a single
agent can plan multi-part work the way a team would. It is a conversational pattern;
there is no CLI command to run it. Trigger it with prompts like:

> Run a status round focused on the broken priority handler.

## Patterns

- Stay self-contained — use only repository files, the current conversation, and live
  memory (`docs/decisions.md`, prior session notes). Do not modify files or contact
  external systems.
- If memory is empty, say `No live workshop memory yet` rather than inventing history.
- Keep each workstream to one short table row.
- End with a concrete action list the participant can use immediately.

Concrete steps:

1. Identify the focus. If none was provided, use `current implementation work`.
2. Inspect repo state at a high level: branch name, changed files, the obvious next lab
   artifact.
3. For each workstream, report four fields — Last work, Next work, Blockers (or `None`),
   Memory note (one relevant live memory, or `No live workshop memory yet`).
4. Combine the updates into one table: `Workstream`, `Last work`, `Next work`,
   `Blockers`, `Memory note`.
5. Summarize cross-workstream risks in three bullets or fewer.
6. Produce a final `Next 15 minutes` checklist with three to five actions.

## Examples

Output starts with `## Status round: <focus>`, then one sentence naming the branch and
changed-file count, then the table, then `### Cross-workstream risks` and
`### Next 15 minutes`.

Example workstream row:

`| backend | Reviewed priority API contract | Add failing pytest for priority sorting | None | Priority sorts high to low |`

## Anti-Patterns

- Inventing completed work or pre-seeded memories.
- Omitting a workstream, or letting one update sprawl into prose.
- Treating this as a command — it is a conversational pattern.

## Done criteria

- Each relevant workstream appears exactly once with all four fields.
- The status round is useful when memory is empty and when memory has grown live.
- No invented completed work.
