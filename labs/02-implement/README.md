# Lab 02: Implement with Squad

In this lab you use a pre-built eight-role Squad to move from a Plan-section spec into implementation work. The goal is not to finish every task. The goal is to see how role specialization, model selection, skills, and live memory change the way you work.

## Learning objectives

By the end of this lab you can:

- Run `squad doctor` to validate the workshop Squad setup.
- Explain why Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security use different model tiers.
- Run the `squad-standup` skill to coordinate multi-role work.
- Run the `spec-to-tasks` skill to convert a spec in `specs/` into a concrete implementation checklist.
- Describe how live memory changes a second task without relying on pre-seeded memories.
- Choose one implementation task from the menu and start it with the right roles.

## Before you start

1. Confirm you are at the repository root.
2. Confirm the app from Phase 2 exists under `app/backend/` and `app/frontend/`.
3. Validate the Squad setup:

   ```bash
   squad doctor
   ```

   Expected result: Squad reports the eight roles, the five skills, and the configured models.

4. Open `squad/squad.yaml` and notice the model tiers:
   - Cheap: `MAI-Code-1-Flash` for Docs and straightforward Tests work.
   - Medium: `Codex` for Frontend, DevOps, Reviewer, and tricky Tests work.
   - High: `Claude Opus` for Backend, Architect, and Security.

## Live walkthrough 1: squad-standup

Use this walkthrough with the facilitator. It demonstrates coordination before anyone edits code.

Run:

```bash
squad skill run squad-standup --focus "priority field implementation"
```

Watch for:

- One row for each role: Frontend, Backend, Docs, Tests, DevOps, Reviewer, Architect, and Security.
- The columns `Last task`, `Next task`, `Blockers`, and `Memory note`.
- Empty memory being reported honestly as `No live workshop memory yet` when nothing has been stored in this workshop session.
- A short `Next 15 minutes` checklist that turns discussion into action.

Facilitator prompt:

> Which role gave the most useful next action, and which role surfaced a blocker the rest of the team might have missed?

## Live walkthrough 2: spec-to-tasks

Use this walkthrough to connect the Plan section to implementation.

Run:

```bash
squad skill run spec-to-tasks --spec specs/plan-agent.md
```

Expected output:

- A checklist file under `squad/tasks/`.
- Tasks grouped around backend tests, backend implementation, frontend tests, frontend implementation, docs, and review.
- Each task includes a primary role, reviewer role, files, validation command, expected result, and commit message.

Open the generated checklist and find the task that covers the target feature:

> Add a `priority` field to to-do items, sortable in the UI high to low, with default `medium` applied to existing seeded items.

Discuss:

- Why does the checklist start with tests?
- Which work belongs to Backend versus Frontend?
- Where should Reviewer and Security appear even though this is not a security feature?

## Reference skills to explore later

These skills are included so you can explore them after the live walkthroughs or during async practice.

### generate-adr

Use when the team makes an architectural decision worth preserving.

Example:

```bash
squad skill run generate-adr --decision "Use the existing DELETE /todos/{todo_id} endpoint for bulk delete by issuing one request per selected item in the frontend."
```

Expected result: a numbered ADR under `docs/adrs/`.

### doc-freshness-audit

Use when code changes may have made docs stale.

Example:

```bash
squad skill run doc-freshness-audit
```

Expected result: `docs/doc-freshness-audit.md` with a claim table that compares docs to code.

### codebase-onboarding-tour

Use when joining the repo or helping a teammate find the right starting point.

Example:

```bash
squad skill run codebase-onboarding-tour
```

Expected result: `docs/codebase-onboarding-tour.md` with Architect, Backend, Frontend, and DevOps perspectives.

## Memory: watch it grow

This workshop demonstrates memory live. Do not pre-seed memories before the lab.

1. Start by running the standup before any workshop-specific memory is created:

   ```bash
   squad skill run squad-standup --focus "first pass"
   ```

   Expected observation: the standup says `No live workshop memory yet` for roles that have no relevant memory.

2. Complete one small task or decision during the lab. Example decision:

   > For this repo, priority sorting means high first, then medium, then low; existing seeded items default to medium.

3. Store that fact using the memory feature available in your Squad environment. Keep it scoped to this workshop repo.

4. Run a second standup:

   ```bash
   squad skill run squad-standup --focus "second pass after priority decision"
   ```

5. Compare the two standups:
   - What changed in the Memory note column?
   - Did any role give a more specific next task?
   - Did the memory reduce repeated explanation?

If your personal memory store already has unrelated entries, leave them alone. The point is to create at least one new workshop-relevant fact live and watch it influence the next Squad interaction.

## Lab task menu

Pick one task. You do not need to complete all three.

### Option A: Implement the priority feature

Use the spec from the Plan section and the generated checklist.

Recommended roles:

- Tests writes the first failing backend and frontend tests.
- Backend implements `Priority`, `TodoCreate.priority`, `TodoUpdate.priority`, `migrate_priorities`, and `/todos?sort=priority`.
- Frontend implements `PrioritySelect`, priority display, and sort toggling.
- Reviewer checks the final diff against the spec.

Validation:

```bash
cd app/backend && uv run pytest
cd app/frontend && npm test -- --run
```

### Option B: Add bulk delete

Add a UI flow that lets users select multiple to-do items and delete them. Keep the first version simple by calling the existing `DELETE /todos/{todo_id}` endpoint once per selected item from the frontend.

Recommended roles:

- Architect confirms that a new backend endpoint is not needed for the workshop version.
- Frontend owns selection state, button behavior, and empty-selection messaging.
- Tests covers selected-item deletion and the disabled state when nothing is selected.
- Docs adds a short note if the user-facing behavior changes.

Validation:

```bash
cd app/frontend && npm test -- --run
```

### Option C: Fix the broken priority handler branch

Use the deliberately broken priority sorting implementation supplied for the Operate story. Reproduce the failure, write the regression test, fix the handler, and keep notes that can feed the SRE section.

Recommended roles:

- Backend reproduces the `/todos?sort=priority` failure.
- Tests writes the regression test that fails before the fix.
- Reviewer checks that the fix restores high-to-low sorting without changing unrelated routes.
- DevOps confirms whether the fix affects build-version or deployment wiring.

Validation:

```bash
cd app/backend && uv run pytest
```

## Stretch

Choose one stretch if you finish early.

### Modify the Squad

Edit `squad/squad.yaml` and try one controlled change:

- Move Reviewer from `Codex` to `Claude Opus` for a high-stakes review.
- Move Docs from `MAI-Code-1-Flash` to `Codex` and compare output quality.
- Add a temporary `Product` role that focuses on participant clarity.

Run:

```bash
squad doctor
```

Discuss whether the change improved the work enough to justify the model cost.

### Write a sixth skill

Create a small skill under `squad/skills/` for one recurring workshop chore. Good candidates:

- `test-failure-summarizer`: turns failing pytest or Vitest output into likely owners.
- `lab-checkpoint-writer`: summarizes what a participant completed and where to resume.
- `release-note-drafter`: writes a short participant-facing change summary.

Keep the skill self-contained: name, description, instructions, concrete steps, output format, and done criteria.

## Wrap-up checkpoint

Before leaving this lab, make sure you can answer:

- Which role should own backend data-shape decisions?
- Which role should own a participant-facing README update?
- Why is `MAI-Code-1-Flash` useful even when stronger models are available?
- What changed after memory was created live?
- Which task would you hand to the Squad next?
