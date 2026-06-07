# Stretch: config-error incident variant

Run this only after the priority-handler incident has been fixed. This scenario breaks runtime configuration instead of application code, so the SRE Agent diagnosis should focus on Container App revision settings and startup logs.

Keep a reset path ready:

```bash
make deploy
```

Expected reset behavior: Phase 3 infrastructure and deployment settings are reapplied from source control.

## Inject the config error

Set these variables to the deployed resource names printed by `make deploy`:

```bash
export AZURE_RESOURCE_GROUP="rg-sdlc-workshop"
export ACA_APP_NAME="sdlcworkshop-backend"
```

Override the Container App command with a typo in the module name:

```bash
az containerapp update \
  --resource-group "$AZURE_RESOURCE_GROUP" \
  --name "$ACA_APP_NAME" \
  --command "uvicorn" \
  --args "app.mian:app --host 0.0.0.0 --port 8000"
```

Expected: a new revision starts with the typo `app.mian:app`, the backend cannot import the FastAPI module, and requests to `/todos?sort=priority` return a 5xx response from the platform while the bad revision is active.

## Expected SRE Agent diagnosis

The SRE Agent should report:

- Impacted endpoint: `GET /todos?sort=priority`
- Evidence: Container App revision startup failure and logs containing `Could not import module "app.mian"`
- Build correlation: if `/version` is unavailable because the app cannot start, state that explicitly and use the active Container App revision image metadata as the deployment clue
- Proposed fix: restore the command to `uvicorn app.main:app --host 0.0.0.0 --port 8000` or redeploy from source with `make deploy`

## Fix the config error

Preferred fix:

```bash
make deploy
```

Direct Azure fix for facilitator recovery:

```bash
az containerapp update \
  --resource-group "$AZURE_RESOURCE_GROUP" \
  --name "$ACA_APP_NAME" \
  --command "uvicorn" \
  --args "app.main:app --host 0.0.0.0 --port 8000"
```

Expected: the next revision starts successfully, `/health` returns HTTP 200, `/todos?sort=priority` returns HTTP 200, and the alert auto-resolves after the evaluation window.
