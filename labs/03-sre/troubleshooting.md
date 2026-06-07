# Operate lab troubleshooting

Use this guide during the SRE loop. Check the failure mode that matches where the loop stopped.

## Alert is not firing

Checks:

1. Confirm the broken handler is deployed:

   ```bash
   curl -i "$BACKEND_URL/todos?sort=priority"
   ```

   Expected: HTTP 500 while the incident is active.

2. Generate enough failed requests for the alert evaluation window:

   ```bash
   for i in {1..30}; do curl -s -o /dev/null -w "%{http_code}\n" "$BACKEND_URL/todos?sort=priority"; sleep 2; done
   ```

3. In Azure Monitor, confirm the alert rule scope is the backend Application Insights or Container App metric resource from Phase 3.
4. Confirm the signal filters the todo endpoint 5xx rate, not only `/health`.
5. Confirm alert auto-resolve is enabled.
6. Confirm the alert is enabled and not suppressed by an action-rule maintenance window.

## SRE Agent is not seeing logs

Checks:

1. Confirm the app still emits telemetry to the Phase 3 Application Insights component.
2. Confirm the SRE Agent identity has Monitor Reader on the resource group and Reader on Application Insights.
3. Run the requests query from `sre-agent-onboarding.md` manually in Application Insights Logs.
4. Run the exceptions query from `sre-agent-onboarding.md` manually in Application Insights Logs.
5. Confirm the SRE Agent is pointed at the same Application Insights resource queried manually.
6. If manual queries show no data, redeploy with `make deploy` and re-check the Phase 3 telemetry configuration.

## Cloud Agent did not pick up the issue

Checks:

1. Confirm Copilot Cloud Agent is enabled for repository `sdlc-workshop-todo`.
2. Confirm the SRE issue is in the same repository, not in a tracking repo.
3. Confirm the issue includes `## Proposed fix` with an actionable change.
4. Confirm the current Cloud Agent trigger was used for the issue.
5. Confirm the repository allows the agent to create branches and PRs.
6. Confirm branch protection requires review but does not block agent branch creation.
7. If the issue was opened before Cloud Agent was enabled, add a new comment asking Cloud Agent to implement the proposed fix or open a fresh incident issue.

## PR did not deploy

Checks:

1. Confirm the Cloud Agent PR was merged into `main`.
2. Confirm GitHub Actions are enabled and the CD workflow from Phase 3 ran after the merge.
3. Confirm the workflow built the backend image with `BUILD_SHA` set from the merge commit SHA.
4. Confirm the image was pushed to ACR and the Container App revision updated.
5. Confirm `/version` returns the merge commit SHA:

   ```bash
   curl -fsS "$BACKEND_URL/version"
   ```

6. Confirm the fixed endpoint returns HTTP 200:

   ```bash
   curl -i "$BACKEND_URL/todos?sort=priority"
   ```

7. If CD is intentionally disabled for the workshop, run `make deploy` from `main`.
8. Wait for the alert auto-resolve window after the endpoint returns HTTP 200.
