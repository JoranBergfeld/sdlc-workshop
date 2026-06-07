---
name: SRE incident diagnosis
about: Capture an Azure SRE Agent diagnosis so Copilot Cloud Agent can produce a fix PR.
title: "[SRE] /todos priority sort returns HTTP 500"
labels: ["sre", "incident", "cloud-agent"]
assignees: ""
---

## Summary
SRE Agent: state whether this is the known priority-sort incident or another 5xx regression, and include when the alert started.

## Impacted endpoint
- Endpoint: `GET /todos?sort=priority`
- Expected healthy response: HTTP 200 with todo items sorted high, medium, low
- Observed response: HTTP 500

## Evidence/logs
SRE Agent: include the App Insights request failure row, exception type and message, and one query or portal link used for evidence. Include a short excerpt only; do not paste secrets.

## Suspected commit
SRE Agent: call `GET /version` on the deployed backend and paste the `commit` value. Use that build SHA to identify the suspect deployment or merge commit.

- `/version` commit:
- Suspected commit or PR:
- Reason this commit is suspect:

## Proposed fix
SRE Agent: describe the smallest code or configuration change. For the priority-sort incident, restore the `PRIORITY_RANK[todo.priority.value]` lookup in `app/backend/app/main.py`.

## Cloud Agent handoff
Cloud Agent: open a PR that implements the proposed fix, keeps the Phase 1 and Phase 3 `/version` plus `BUILD_SHA` wiring unchanged, and includes a backend verification note for `GET /todos?sort=priority`.
