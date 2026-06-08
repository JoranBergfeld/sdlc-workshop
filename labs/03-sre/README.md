# 🔧 Operate Station — Watch Agents Close the Incident Loop

> **Station goal:** see a real incident get diagnosed, handed off, fixed, and verified by **two agents passing the baton** across the dev/ops boundary — with a human only reviewing and merging.

## 📖 Overview

The final station on the SDLC is **operating** what you built. You'll deploy the TODO app to Azure, onboard an **Azure SRE Agent** with least-privilege access, inject a deliberate regression into the priority feature, and then watch the end-to-end loop close:

> **Azure alert → SRE Agent diagnoses (logs + the running build's commit) → GitHub Issue → Copilot Cloud Agent opens a PR → human review → merge → redeploy → alert auto-resolves.**

This is the workshop's punchline. In the Plan station you specced a feature; in the Implement station a Squad built it; here you watch agents *operate* it — one agent diagnosing in production and a second agent writing the fix.

## 🤔 Why This Matters

Incident response is where "Copilot as an agent" stops being a developer convenience and becomes an **operations capability**. The interesting moment isn't any single agent — it's the **handoff**: the SRE Agent never touches code, and the Cloud Agent never touches Azure. Each works within tight, least-privilege scopes, and the GitHub Issue is the contract between them. That separation is exactly what makes the pattern safe enough to consider for real systems. This station shows the shape of that loop end to end so you can reason about adopting it.

## 🧩 The Scenario

> _A change to the priority-sorting handler ships to production. The deployment succeeds, health checks pass, pods are green. But `GET /todos?sort=priority` starts returning HTTP 500. Users notice before the dashboards do. Somewhere between "the build is healthy" and "the feature is broken" is exactly the gap an SRE Agent is built to close — by correlating the failing requests with the specific commit that's actually running._

You'll create that scenario on purpose, then watch the agents detect, diagnose, and remediate it.

## 🎯 What You'll Learn

By the end of this station you can:

- Deploy a containerized app to Azure (Container Apps + Static Web Apps) with one command.
- Onboard an SRE Agent with **least-privilege** scopes (read-only telemetry, issue-write only).
- Observe a **closed agent-to-agent loop**: SRE Agent → Issue → Cloud Agent → PR → human → redeploy.
- Use a `/version` endpoint and build-SHA telemetry to **ground** a diagnosis in the running build.

## ⏱️ Timing Reality

The full loop normally takes **20–45 minutes wall-clock** — alert evaluation, SRE investigation, issue creation, Cloud Agent pickup, PR review, container rebuild, redeploy, and alert auto-resolve all take real time. Most participants will **not** complete it live, and that's fine.

> **This station is a follow-along reference of an end-to-end workflow, not a fork-this-exact-repo exercise.** The intro teaser carries the payoff in 60–90 seconds; the live run is best-effort. Branch/CD mechanics are deliberately left open so you can reproduce the *shape* of the loop in your own repo.

This station consumes the `/version` endpoint and the `BUILD_SHA` deployment wiring already built into the app. Don't rebuild that mechanism here — use it to correlate the deployed app with the commit currently running.

## 🏗️ How the Loop Fits Together

```
   ┌────────────┐   500s    ┌──────────────┐   reads logs +    ┌─────────────┐
   │  Azure     │ ────────▶ │ Azure Monitor│ ───────────────▶  │  SRE Agent  │
   │ Container  │  errors   │  5xx alert   │   fires alert     │ (read-only) │
   │  App       │           └──────────────┘                   └──────┬──────┘
   └────────────┘                                                     │ correlates
        ▲                                                             │ failure ↔ /version commit
        │ redeploy                                                    ▼ opens
        │                                                      ┌─────────────┐
   ┌────┴───────┐   merge    ┌──────────────┐   picks up issue │  GitHub     │
   │  Human     │ ◀───────── │ Copilot Cloud│ ◀─────────────── │  Issue      │
   │  reviewer  │   PR       │  Agent (PR)  │                  │ (diagnosis) │
   └────────────┘            └──────────────┘                  └─────────────┘
```

**The handoff in one line:** the SRE Agent *reads telemetry and writes an issue*; the Cloud Agent *reads the issue and writes a PR*; the human *reviews, merges, and redeploys*. No agent does the other's job.

## 📦 What You'll Produce

- A deployed backend on Azure Container Apps and frontend on Azure Static Web Apps.
- An SRE Agent connected to the Azure alert and the GitHub repository.
- A deliberate priority-sort incident that returns HTTP 500 from `GET /todos?sort=priority`.
- A GitHub Issue created from [`.github/ISSUE_TEMPLATE/sre-incident.md`](../../.github/ISSUE_TEMPLATE/sre-incident.md).
- A Copilot Cloud Agent PR that restores correct priority sorting.

---

## 🚀 Phase 1: Deploy

**What & why:** stand up the full environment in one command so there's a live system to break. The deploy provisions ACR, the Container Apps environment + app, the Static Web App, Log Analytics, Application Insights, and the 5xx metric alert that drives the whole loop.

1. Run the deploy script from the repo root:

   ```bash
   # macOS / Linux
   ./scripts/deploy.sh
   ```

   ```powershell
   # Windows (PowerShell)
   ./scripts/deploy.ps1
   ```

   > A `make deploy` convenience wrapper is the intended alias for this command; until it exists, call the script directly. The script provisions or updates ACR, Azure Container Apps, Static Web Apps, Log Analytics, Application Insights, and the 5xx metric alert.

   > **Region:** the deploy targets **EU regions** by default (`westeurope`). If your subscription lacks a region, override it — `LOCATION=swedencentral ./scripts/deploy.sh` (or `$env:LOCATION='swedencentral'` on Windows). See [Choose Your Deployment Region](../../prerequisites.md#5-choose-your-deployment-region-operate-station) for the full allowed-region list.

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

   **Expected:** `/health` returns `{"status":"ok"}`, `/version` returns JSON with `version` and `commit`, and `/todos?sort=priority` returns **HTTP 200** before the incident is injected.

## 🤝 Phase 2: Onboard the SRE Agent

**What & why:** give the SRE Agent exactly enough access to diagnose — and nothing more. Least privilege is the safety story of this whole pattern: the agent can read telemetry and write an issue, but it cannot deploy or push code.

Onboard the SRE Agent with **only** these scopes:

- Azure Monitor **Reader** on the workshop resource group
- **Reader** on the Application Insights component
- GitHub repository `contents:read` and `issues:write` via a fine-grained PAT or GitHub App

Point the SRE Agent at the Phase 1 5xx alert and this GitHub repository. The SRE Agent opens an issue; it does **not** push code.

## 💥 Phase 3: Inject the Incident

**What & why:** ship the broken priority handler so `GET /todos?sort=priority` starts returning HTTP 500. This is the realistic "healthy build, broken feature" gap the SRE Agent is built to catch.

Use either the provided branch or the standalone patch.

### Option A: use the provided branch

The `broken-priority-handler` branch already exists on the upstream repo, so just fetch it and open a PR:

```bash
git fetch origin broken-priority-handler
git switch broken-priority-handler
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

> **The fix is the reverse of the patch.** Applying it flips `GET /todos?sort=priority` from HTTP 200 to HTTP 500; reversing it (`git apply --recount --reverse infra/incident.patch`) is the intended fix the Cloud Agent PR should produce.

## 👀 Phase 4: Watch the Loop Close

**What & why:** this is the payoff — observe each agent do its part and hand off cleanly. Watch for the moment the SRE Agent grounds its diagnosis in the *actual running commit* via `/version`.

1. Generate failing traffic after the broken handler deploys:

   ```bash
   for i in {1..20}; do curl -s -o /dev/null -w "%{http_code}\n" "$BACKEND_URL/todos?sort=priority"; sleep 3; done
   ```

   **Expected:** repeated `500` responses.

2. Watch Azure Monitor for the Phase 1 alert to fire.
3. Watch the SRE Agent investigate App Insights request failures and exceptions.
4. Confirm the SRE Agent calls `GET /version` and uses the returned `commit` as the suspected build SHA.
5. Confirm the SRE Agent opens a GitHub Issue using [`.github/ISSUE_TEMPLATE/sre-incident.md`](../../.github/ISSUE_TEMPLATE/sre-incident.md).
6. Make sure **Copilot Cloud Agent** is enabled for the repo so it picks up the issue and opens a PR that restores the correct `PRIORITY_RANK[todo.priority.value]` lookup.
7. Review and merge the Cloud Agent PR.
8. Wait for CD to rebuild and redeploy. If CD is not automatic, run `./scripts/deploy.sh` (or `./scripts/deploy.ps1` on Windows).
9. Re-run the endpoint check and wait for the alert to auto-resolve:

   ```bash
   curl -i "$BACKEND_URL/todos?sort=priority"
   curl -fsS "$BACKEND_URL/version"
   ```

   **Expected:** `/todos?sort=priority` returns **HTTP 200** again, and `/version` reports the build SHA for the fixed deployment.

## 🌱 Phase 5: Stretch — A Second Scenario

As a second scenario after the priority incident is fixed, inject a **runtime-configuration error** instead of a code bug — for example, set a bad environment variable on the Container App revision so the app fails **before** request handling. This teaches a different diagnosis path: container startup logs and revision configuration instead of a code typo in the priority handler.

## 🛟 Troubleshooting

Four failure modes are common — and each maps to one scope in the loop:

- **The alert isn't firing.** Check the 5xx metric alert rule and that failing traffic actually reached Application Insights.
- **The SRE Agent isn't seeing logs.** Confirm its Azure Monitor **Reader** scope on the resource group and the App Insights component.
- **The Cloud Agent didn't pick up the issue.** Confirm Copilot Cloud Agent is enabled for the repo and the issue was created.
- **The PR didn't deploy.** Confirm the CD path ran (or run `./scripts/deploy.sh` / `./scripts/deploy.ps1` manually) and the new build SHA is live via `/version`.

## 🧹 Cleanup

Azure resources keep costing money while they exist. When you're done:

```bash
# macOS / Linux
./scripts/destroy.sh
```

```powershell
# Windows (PowerShell)
./scripts/destroy.ps1
```

## ✅ Wrap-Up Checkpoint

Before leaving this station, make sure you can answer:

- What is each agent allowed to do, and where is that boundary enforced?
- How did the SRE Agent *ground* its diagnosis in the actually-running build rather than guessing?
- What artifact is the contract handed from the SRE Agent to the Cloud Agent?
- What made the alert auto-resolve, and why does that prove the loop closed?
- How would you reproduce this loop's shape in your own repository?
