# OpenSpec Lab: Spec the TODO App

Tested on: 2026-06-07
Pinned tool versions: the release owner records the OpenSpec CLI version pin from `prerequisites.md` before delivery.

## Description
OpenSpec is a lightweight structured spec system where a change lives in `openspec/changes/<change-id>/` with `proposal.md`, `tasks.md`, `design.md`, and spec deltas. For this lab, the change describes creating the **whole TODO app**, so the change id is `todo-app`.

## How to use it

> **Requires the OpenSpec CLI** — `npm i -g @fission-ai/openspec` (see [`prerequisites.md`](../../prerequisites.md#plan--optional-only-if-you-author-specs-yourself)). Skip the install if you only want to read the reference change under [`specs/openspec/changes/todo-app/`](../../specs/openspec/changes/todo-app/).

Create the change:

```bash
cd /home/jbergfeld/vcs/sdlc-workshop
mkdir -p specs/openspec
cd specs/openspec
openspec change add todo-app
mkdir -p changes/todo-app/specs/todos
```

Edit these files for the app:

```text
changes/todo-app/proposal.md
changes/todo-app/tasks.md
changes/todo-app/design.md
changes/todo-app/specs/todos/spec.md
```

The proposal must describe a FastAPI + React TODO app over an in-memory seeded store: TODO items with `id`, `title`, `completed`, `priority` (`low`/`medium`/`high`, default `medium`), and `created_at`; a REST API with `GET /health`, `GET /version`, `GET /todos` (`sort=created|priority`), `POST`/`PATCH`/`DELETE /todos`; seeded legacy items migrated to `medium` via `migrate_priorities()`; and a React UI to add, list, complete, delete, and sort TODOs.

Validate the change:

```bash
openspec validate todo-app --strict
```

Compare with the workshop reference:

```bash
grep -R "sort=priority" changes/todo-app
grep -R "GET /version" changes/todo-app
grep -R "migrate_priorities()" changes/todo-app
```

## When to consider it
- Consider OpenSpec when you want a version-controlled proposal before implementation starts.
- Consider OpenSpec when Markdown-as-source-of-truth fits the team and pull-request review is the main governance mechanism.
- Consider OpenSpec when Plan Agent output feels too unstructured but SpecKit feels too heavy.
- Avoid OpenSpec when the team cannot install the CLI or does not want to maintain spec deltas after the lab.
