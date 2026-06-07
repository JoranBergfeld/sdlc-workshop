# GitHub Cloud Agent setup guide

## Goal

Enable Copilot Cloud Agent so a GitHub Issue opened by the SRE Agent can become a reviewed PR. The SRE Agent diagnoses and writes the issue. Cloud Agent reads that issue, changes code in a branch, and opens a PR. A human reviews and merges.

## Responsibility split

| Actor | Allowed action |
|---|---|
| SRE Agent | Read Azure telemetry, read repo contents, write GitHub Issues |
| Copilot Cloud Agent | Create branch, edit code, open PR |
| Human reviewer | Review, merge, and redeploy |

## 1. Enable Copilot Cloud Agent for the repo

1. Open GitHub repository `sdlc-workshop-todo`.
2. Open Settings.
3. Open Copilot or Copilot coding agent settings.
4. Enable the coding agent for this repository.
5. Confirm GitHub Actions are enabled for the repository.
6. Confirm branch protection still requires human review before merge.

Verification: create a short test issue titled `Cloud Agent smoke test`, ask Copilot Cloud Agent to propose a documentation-only PR, then close the issue and PR after confirming the agent can start.

## 2. Create the SRE Agent GitHub credential

Prefer a GitHub App installation:

- Repository access: only `sdlc-workshop-todo`
- Metadata: read
- Contents: read
- Issues: read and write

Fine-grained PAT alternative:

- Resource owner: the account or organization that owns `sdlc-workshop-todo`
- Repository access: only `sdlc-workshop-todo`
- Expiration: 7-30 days for workshops
- Contents: read-only
- Issues: read and write
- Metadata: read-only

Do not grant the SRE Agent credential contents write, pull requests write, actions write, secrets access, administration, or access to all repositories.

## 3. Configure the issue-to-PR handoff

Use the repository's current Cloud Agent trigger. If the UI offers multiple triggers, choose the one that starts work from a GitHub Issue and opens a PR.

The SRE Agent issue must include:

- `## Summary`
- `## Impacted endpoint`
- `## Evidence/logs`
- `## Suspected commit`
- `## Proposed fix`

For the priority incident, the proposed fix should say: restore the `PRIORITY_RANK[todo.priority.value]` lookup in `app/backend/app/main.py` and keep the Phase 1 and Phase 3 `/version` plus `BUILD_SHA` wiring unchanged.

## Least-privilege checklist

Use this least-privilege checklist before the workshop handoff:

- SRE Agent can write issues but cannot write repository contents.
- SRE Agent can read App Insights logs but cannot mutate Azure resources.
- Cloud Agent creates a PR; it does not merge directly to `main`.
- Branch protection requires human review.
- The PR diff changes the broken handler only; `/version`, `BUILD_SHA`, deployment credentials, and alert definitions remain unchanged.
- Workshop PATs are deleted or expire after the event.
