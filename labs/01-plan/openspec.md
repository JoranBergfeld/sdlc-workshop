# OpenSpec Lab: Spec the Priority Field

Tested on: 2026-06-07
Pinned tool versions: release owner records the OpenSpec CLI version pin from `prerequisites.md` before delivery.

## Description
OpenSpec is a lightweight structured spec system where a change lives in `openspec/changes/<change-id>/` with `proposal.md`, `tasks.md`, `design.md`, and spec deltas. For this lab, the change id is `priority-field`.

## How to use it
Create the change:

```bash
cd /home/jbergfeld/vcs/sdlc-workshop
mkdir -p specs/openspec
cd specs/openspec
openspec change add priority-field
mkdir -p changes/priority-field/specs/todos
```

Edit these files for the priority feature:

```text
changes/priority-field/proposal.md
changes/priority-field/tasks.md
changes/priority-field/design.md
changes/priority-field/specs/todos/spec.md
```

The proposal must say that TODO priority values are `low`, `medium`, and `high`, the default is `medium`, seeded legacy items are migrated by `migrate_priorities()`, and `GET /todos?sort=priority` sorts high-to-low.

Validate the change:

```bash
openspec validate priority-field --strict
```

Compare with the workshop reference:

```bash
grep -R "GET /todos?sort=priority" changes/priority-field
grep -R "migrate_priorities()" changes/priority-field
```

## When to consider it
- Consider OpenSpec when you want a version-controlled proposal before implementation starts.
- Consider OpenSpec when Markdown-as-source-of-truth fits the team and pull-request review is the main governance mechanism.
- Consider OpenSpec when Plan Agent output feels too unstructured but SpecKit feels too heavy.
- Avoid OpenSpec when the team cannot install the CLI or does not want to maintain spec deltas after the lab.
