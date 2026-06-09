# Prerequisites & Setup ✅

Read this before the workshop — ideally **the day before**. The Plan and Implement stations need only GitHub Copilot and this repo. The **Operate station needs an Azure subscription** and a few setup steps (resource-provider registration, agent enablement) that are slow or easy to forget under time pressure. Front-loading them is the difference between a smooth session and watching a spinner.

---

## 🧭 What each station requires

You don't need everything to get value. Pick the station(s) you want and install accordingly.

| You want to do… | You need |
|---|---|
| **🧩 Plan only** | GitHub Copilot (CLI or VS Code), this repo. Optionally the OpenSpec and SpecKit CLIs to author specs yourself. |
| **🛠️ Implement only** | GitHub Copilot, Node.js ≥ 22.5, the Squad CLI, and the local app toolchain (Python + `uv`, Node/npm). |
| **🔧 Operate** | All of the above **plus** an Azure subscription, Azure CLI, Docker, GitHub CLI, and Copilot Cloud Agent + SRE Agent access. |

---

## 1. Accounts & Access

| Requirement | Notes |
|---|---|
| **GitHub account with Copilot** | Required for every station. |
| **GitHub Copilot Cloud Agent** enabled for your repo | Operate station only. Enable at `https://github.com/<owner>/<repo>/settings/copilot/coding_agent`. |
| **Azure subscription** | Operate station only. You need rights to create resource groups and resources (Contributor on a subscription or resource group). |
| **Azure SRE Agent access** | Operate station only. Availability is region-limited — see the [SRE Agent docs](https://sre.azure.com/) for current regions. |

---

## 2. Tools to Install

The pre-flight script (`scripts/preflight.sh` on macOS/Linux, `scripts/preflight.ps1` on Windows) checks for these. Install whatever matches your chosen station(s).

### Core (Plan + Implement)

| Tool | Why | Install |
|---|---|---|
| **GitHub Copilot CLI** | `/plan`, conversational agents | [Copilot CLI docs](https://docs.github.com/copilot) |
| **Node.js ≥ 22.5 + npm** | Squad CLI + React frontend | [nodejs.org](https://nodejs.org/) |
| **Python 3.12** | FastAPI backend | [python.org](https://www.python.org/) |
| **uv** | Python env + test runner | [astral.sh/uv](https://docs.astral.sh/uv/) |
| **Squad CLI** | The 8-role Squad (Implement) | `npm i -g @bradygaster/squad-cli` |

> **Squad is experimental (alpha).** The Implement lab was validated against **squad v0.9.1** (`@bradygaster/squad-cli`). Commands and output may drift in newer releases — if something looks different, trust the live tool over the script.

> **Register the Squad agent (`squad init`).** Besides the `squad` CLI, the coordinator
> also appears as a selectable Copilot agent in the **VS Code agent dropdown** and the
> **GitHub Copilot CLI agent picker**, sourced from `.github/agents/squad.agent.md`. This
> repo commits that file, so a cloned workshop repo already has the **Squad** agent
> registered. If you skip ahead to the Implement station in **your own repository**
> instead, run `squad init` once to generate `.github/agents/squad.agent.md` (and the
> `.squad/` team) so the agent shows up in the dropdown/picker.

### Plan — optional (only if you author specs yourself)

The Plan station ships **reference specs for all three tools**, so you can compare them without installing anything. Install a CLI only for the tool you want to author yourself:

| Tool | Why | Install |
|---|---|---|
| **OpenSpec CLI** | Author the OpenSpec change in [`openspec.md`](labs/01-plan/openspec.md) (`openspec change add`, `openspec validate`) | `npm i -g @fission-ai/openspec` |
| **SpecKit (`specify`)** | Run the SpecKit workflow in [`speckit.md`](labs/01-plan/speckit.md) (`/constitution`, `/specify`, `/plan`, `/tasks`) | No install — run via `uvx --from git+https://github.com/github/spec-kit.git specify …` |

> **Both are optional and Plan-only.** The Plan Agent path needs nothing beyond Copilot. OpenSpec and SpecKit evolve quickly — pin the versions you test with (record the OpenSpec CLI version and SpecKit commit you validated) before delivering the workshop.

### Additional (Operate)

| Tool | Why | Install |
|---|---|---|
| **Azure CLI (`az`)** | Provision + query Azure | [Azure CLI install](https://learn.microsoft.com/cli/azure/install-azure-cli) |
| **Docker** | Build the backend image (daemon must be running) | [docs.docker.com](https://docs.docker.com/get-docker/) |
| **GitHub CLI (`gh`)** | Issues, PRs, repo checks | [cli.github.com](https://cli.github.com/) |

---

## 3. Authenticate

```bash
# GitHub
gh auth login

# Azure (Operate station)
az login
az account show   # confirm the right subscription is active
```

If you have more than one subscription, set the one you want to use:

```bash
az account set --subscription "<subscription-id-or-name>"
```

---

## 4. Register Azure Resource Providers (Operate station)

The deploy uses Azure Container Apps, Container Registry, Static Web Apps, Log Analytics, and Application Insights. Their resource providers must be registered on your subscription. The pre-flight script (`scripts/preflight.sh` on macOS/Linux, `scripts/preflight.ps1` on Windows) does this for you, but you can run it manually:

```bash
az provider register --namespace Microsoft.App
az provider register --namespace Microsoft.ContainerRegistry
az provider register --namespace Microsoft.Web
az provider register --namespace Microsoft.OperationalInsights
az provider register --namespace Microsoft.Insights
```

Registration is usually quick but can take a few minutes. Wait for each to show `Registered`:

```bash
az provider show --namespace Microsoft.App --query registrationState -o tsv
```

---

## 5. Choose Your Deployment Region (Operate station)

By default everything deploys to **EU regions** — no arguments needed. The Bicep template exposes two region parameters with hard-validated allowed lists, so an invalid region is rejected before anything is provisioned:

| Parameter | Env var (scripts) | Default | Allowed values |
| --- | --- | --- | --- |
| `location` (ACR, Container Apps, Log Analytics, App Insights, alert) | `LOCATION` | `westeurope` | `westeurope`, `northeurope`, `swedencentral`, `francecentral`, `germanywestcentral`, `norwayeast`, `switzerlandnorth`, `uksouth`, `italynorth`, `polandcentral`, `spaincentral` |
| `staticWebAppLocation` (Static Web App) | `STATIC_WEB_APP_LOCATION` | `westeurope` | `westeurope`, `eastus2`, `centralus`, `westus2`, `eastasia` |

> **Why two parameters?** Azure Static Web Apps are available in only a handful of regions, and **West Europe is the single EU option** — it can't follow `location` into Sweden, France, etc. The main resources stay flexible across 11 EU regions; the Static Web App defaults to West Europe with US/Asia regions as fallbacks.

If your subscription doesn't have a region enabled, pick another from the allowed list. Override via environment variables:

```bash
# macOS / Linux — e.g. run everything in Sweden Central
LOCATION=swedencentral ./scripts/deploy.sh
```

```powershell
# Windows (PowerShell)
$env:LOCATION = 'swedencentral'; ./scripts/deploy.ps1
```

To add a region that isn't listed, edit the `@allowed()` lists in [`infra/main.bicep`](infra/main.bicep) — but verify the region supports **every** resource type first (`az provider show --namespace Microsoft.Web --query "resourceTypes[?resourceType=='staticSites'].locations | [0]"`).

---

## 6. Run the Pre-flight Check

From the repo root:

```bash
# macOS / Linux
./scripts/preflight.sh
```

```powershell
# Windows (PowerShell)
./scripts/preflight.ps1
```

This single script validates the whole environment so there are no surprises during the workshop. It checks:

- Azure CLI login and an active subscription
- Required Azure resource providers (registers any that are missing)
- GitHub CLI authentication and repo reachability
- A reminder to enable Copilot Cloud Agent for the repo
- Local developer tools (`docker`, `node`, `npm`, `python3.12`, `uv`) and a running Docker daemon
- The Squad setup via `squad doctor`

> **Run this the day before.** Provider registration, Docker, and agent enablement are the items most likely to bite you if left to the morning of the workshop.

A clean run ends with `==> Preflight complete`. Two Squad warnings about `vscode-jsonrpc` and `@github/copilot-sdk` are normal and harmless.

---

## 7. Smoke-Test Locally (optional but recommended)

Confirm the app runs before deploying anything.

**Backend:**

```bash
cd app/backend
uv run pytest          # tests pass
uv run uvicorn app.main:app --reload   # serves on http://localhost:8000
```

**Frontend:**

```bash
cd app/frontend
npm ci
npm test -- --run      # tests pass
npm run dev            # serves on http://localhost:5173
```

---

## 💰 A Note on Azure Cost (Operate station)

The Operate station provisions real Azure resources (Container Apps, Container Registry, Static Web Apps, Log Analytics, Application Insights). Costs are modest for a workshop session, but **resources keep costing money while they exist**. When you're done:

```bash
# macOS / Linux
./scripts/destroy.sh
```

```powershell
# Windows (PowerShell)
./scripts/destroy.ps1
```

Budget a few dollars to be safe, and tear down promptly. Log Analytics soft-delete and name collisions can bite if a resource group is left half-deleted.

---

## You're Ready 🎉

When `./scripts/preflight.sh` (macOS/Linux) or `./scripts/preflight.ps1` (Windows) passes (or, for Plan/Implement only, you have Copilot and the repo), pick a station:

- 🧩 [Plan](labs/01-plan/README.md)
- 🛠️ [Implement](labs/02-implement/README.md)
- 🔧 [Operate](labs/03-sre/README.md)
