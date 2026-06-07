# Lab 03: SRE / Operate

This lab shows the operate-side handoff: Azure alert -> SRE Agent diagnosis -> GitHub Issue -> Copilot Cloud Agent PR -> human review -> redeploy -> alert clears.

This lab consumes the Phase 1 `/version` endpoint and the Phase 3 `BUILD_SHA` deployment wiring. Do not rebuild that mechanism here; use it to correlate the deployed app with the commit that is currently running.

## Timing reality

The full loop normally takes 20-45 minutes wall-clock because alert evaluation, SRE Agent investigation, issue creation, Cloud Agent pickup, PR review, container rebuild, redeploy, and alert auto-resolve all take time. The workshop intro should use the 60-90 second pre-recorded teaser described in `teaser-recording.md`; the live lab run is best-effort follow-along material.

## What you will produce

- A deployed backend on Azure Container Apps and frontend on Azure Static Web Apps
- An SRE Agent connected to the Azure alert and the GitHub repository
- A deliberate priority-sort incident that returns HTTP 500 from `GET /todos?sort=priority`
- A GitHub Issue using `.github/ISSUE_TEMPLATE/sre-incident.md`
- A Copilot Cloud Agent PR that restores correct priority sorting

## Phase 1: Deploy

1. Run the deployment wrapper from the repo root:

   ```bash
   make deploy
   ```

   Expected: the script provisions or updates ACR, Azure Container Apps, Static Web Apps, Log Analytics, Application Insights, and the 5xx metric alert from Phase 3.

2. Set `BACKEND_URL` from the deployed Container App. These names match the workshop defaults used by the deploy script:

   ```bash
   export AZURE_RESOURCE_GROUP="rg-sdlc-workshop"
   export ACA_APP_NAME="sdlcworkshop-backend"
   export BACKEND_URL="https://$(az containerapp show --resource-group "$AZURE_RESOURCE_GROUP" --name "$ACA_APP_NAME" --query properties.configuration.ingress.fqdn -o tsv)"
   ```

3. Verify the healthy app:

   ```bash
   curl -fsS "$BACKEND_URL/health"
   curl -fsS "$BACKEND_URL/version"
   curl -i "$BACKEND_URL/todos?sort=priority"
   ```

   Expected: `/health` returns `{"status":"ok"}`, `/version` returns JSON with `version` and `commit`, and `/todos?sort=priority` returns HTTP 200 before the incident is injected.

## Phase 2: Onboard SRE Agent

Follow `sre-agent-onboarding.md`.

Grant only these scopes:

- Azure Monitor Reader on the workshop resource group
- Reader on the Application Insights component
- GitHub repository `contents:read` and `issues:write` through a fine-grained PAT or GitHub App

Point the SRE Agent at the Phase 3 5xx alert and this GitHub repository. The SRE Agent opens an issue; it does not push code.

## Phase 3: Inject incident

Use either the provided branch or the standalone patch.

### Option A: use the provided branch

```bash
git fetch origin broken-priority-handler
git switch broken-priority-handler
git push -u origin broken-priority-handler
gh pr create --base main --head broken-priority-handler --title "test: inject priority handler incident" --body "Workshop incident seed: priority sorting returns HTTP 500."
```

Merge that PR to trigger the normal CD path.

### Option B: apply the patch in your own repo

```bash
git switch main
git pull --ff-only
git switch -c inject-priority-incident
git apply --recount infra/incident.patch
git add app/backend/app/main.py
git commit -m "test: inject priority handler incident"
git push -u origin inject-priority-incident
gh pr create --base main --head inject-priority-incident --title "test: inject priority handler incident" --body "Workshop incident seed: priority sorting returns HTTP 500."
```

Merge that PR to deploy the broken handler.

The fix is the reverse of the patch:

```bash
git apply --recount --reverse infra/incident.patch
```

Applying the patch changes `GET /todos?sort=priority` from HTTP 200 to HTTP 500. Reversing the patch is the intended fix that the Cloud Agent PR should produce.

## Phase 4: Watch the loop close

1. Generate failing traffic after the broken handler deploys:

   ```bash
   for i in {1..20}; do curl -s -o /dev/null -w "%{http_code}\n" "$BACKEND_URL/todos?sort=priority"; sleep 3; done
   ```

   Expected: repeated `500` responses.

2. Watch Azure Monitor for the Phase 3 alert to fire.
3. Watch the SRE Agent investigate App Insights request failures and exceptions.
4. Confirm the SRE Agent calls `GET /version` and uses the returned `commit` as the suspected build SHA.
5. Confirm the SRE Agent opens a GitHub Issue using `.github/ISSUE_TEMPLATE/sre-incident.md`.
6. Use the Cloud Agent setup from `cloud-agent-setup.md` so Copilot Cloud Agent opens a PR that restores the correct `PRIORITY_RANK[todo.priority.value]` lookup.
7. Review and merge the Cloud Agent PR.
8. Wait for CD to rebuild and redeploy. If CD is not automatic, run `make deploy`.
9. Re-run the endpoint check and wait for alert auto-resolve:

   ```bash
   curl -i "$BACKEND_URL/todos?sort=priority"
   curl -fsS "$BACKEND_URL/version"
   ```

   Expected: `/todos?sort=priority` returns HTTP 200 and `/version` reports the build SHA for the fixed deployment.

## Phase 5: Stretch second scenario

Run `config-error-stretch.md` after the priority incident has been fixed. The stretch incident changes runtime configuration so the app fails before request handling. It teaches a different diagnosis path: container startup logs and revision configuration instead of a code typo in the priority handler.

## Troubleshooting

Use `troubleshooting.md` for the four expected failure modes: alert is not firing, SRE Agent is not seeing logs, Cloud Agent did not pick up the issue, and PR did not deploy.
