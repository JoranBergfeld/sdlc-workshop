# SRE Agent onboarding walkthrough

UI labels change often. Follow the intent of each step if the portal text has moved, and refresh the screenshots before each workshop run.

## Prerequisites

- `make deploy` completed successfully
- The Phase 3 5xx alert exists and has auto-resolve enabled
- You can assign Azure RBAC roles in the workshop resource group
- You can create either a fine-grained GitHub PAT or a GitHub App installation for this repo
- Copilot Cloud Agent setup is completed with `cloud-agent-setup.md`

## Screenshot markers

Every line beginning with `📸 Capture screenshot:` is a facilitator capture point. Store screenshots with the lab materials or slide deck, not inside this repo unless the workshop owner explicitly wants image assets committed.

## 1. Create or open the SRE Agent

1. Open the Azure Portal.
2. Search for `SRE Agent` from the top search box. If the product surface has moved, search from Azure Monitor or Copilot for Azure.
3. Select the subscription that contains the workshop resource group.
4. Create a new SRE Agent named `sdlc-workshop-sre-agent`.
5. Select the workshop resource group created by `make deploy`.

📸 Capture screenshot: SRE Agent creation page showing subscription, resource group, and agent name.

## 2. Grant Azure scopes

Grant the agent identity only these Azure roles:

| Scope | Role | Why |
|---|---|---|
| Workshop resource group | Monitor Reader | Read alert state, metrics, and monitor resources |
| Application Insights component | Reader | Read request, dependency, trace, and exception telemetry |

Steps:

1. Open the workshop resource group.
2. Open Access control (IAM).
3. Add role assignment: `Monitor Reader`.
4. Select the SRE Agent managed identity or service principal.
5. Open the Application Insights resource created by Phase 3.
6. Open Access control (IAM).
7. Add role assignment: `Reader`.
8. Select the same SRE Agent identity.

📸 Capture screenshot: resource group IAM page showing Monitor Reader assigned to the SRE Agent.
📸 Capture screenshot: Application Insights IAM page showing Reader assigned to the SRE Agent.

## 3. Connect the GitHub repository

Prefer a GitHub App installation. Use a fine-grained PAT only when the SRE Agent UI cannot install a GitHub App.

Required repository permissions:

| Permission | Level |
|---|---|
| Metadata | Read |
| Contents | Read |
| Issues | Read and write |

Do not grant contents write, pull request write, administration, secrets, actions write, or organization-wide access to the SRE Agent credential.

Steps:

1. In the SRE Agent setup page, choose GitHub as the code host.
2. Select repository `sdlc-workshop-todo`.
3. Authenticate with the GitHub App installation or paste the fine-grained PAT.
4. Confirm the connection test can read repository contents.
5. Confirm the issue creation test can open an issue, then close the test issue.

📸 Capture screenshot: GitHub connection page showing repo `sdlc-workshop-todo` and read contents/write issues scopes.

## 4. Point the SRE Agent at the alert and investigation workflow

1. In the SRE Agent, add the Phase 3 alert rule for the todo endpoint 5xx rate.
2. Set the target service to the backend Container App.
3. Set the telemetry source to the Application Insights component.
4. Add these investigation instructions:

   ```text
   When the todo endpoint 5xx alert fires:
   1. Query App Insights requests and exceptions for GET /todos?sort=priority.
   2. Call the deployed backend GET /version endpoint and record the commit value.
   3. Use the commit value as the suspected build SHA in the GitHub issue.
   4. Open a GitHub issue with .github/ISSUE_TEMPLATE/sre-incident.md.
   5. Do not push code. Copilot Cloud Agent owns the PR.
   ```

5. Save the SRE Agent configuration.

📸 Capture screenshot: alert selection page showing the todo 5xx alert.
📸 Capture screenshot: saved investigation instructions.

## 5. Validate telemetry access

Run these queries from Application Insights Logs while the app is healthy and again after incident injection.

Requests:

```kusto
requests
| where timestamp > ago(2h)
| where url has "/todos" and url has "sort=priority"
| summarize total=count(), failures=countif(success == false) by resultCode, bin(timestamp, 5m)
| order by timestamp desc
```

Exceptions:

```kusto
exceptions
| where timestamp > ago(2h)
| order by timestamp desc
| project timestamp, type, outerMessage, operation_Id, cloud_RoleName
| take 20
```

📸 Capture screenshot: requests query showing 500 responses after the incident.
📸 Capture screenshot: exceptions query showing the priority-rank KeyError after the incident.
