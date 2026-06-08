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

The pre-flight script (`scripts/preflight.sh`) checks for these. Install whatever matches your chosen station(s).

### Core (Plan + Implement)

| Tool | Why | Install |
|---|---|---|
| **GitHub Copilot CLI** | `/plan`, conversational agents | [Copilot CLI docs](https://docs.github.com/copilot) |
| **Node.js ≥ 22.5 + npm** | Squad CLI + React frontend | [nodejs.org](https://nodejs.org/) |
| **Python 3.12** | FastAPI backend | [python.org](https://www.python.org/) |
| **uv** | Python env + test runner | [astral.sh/uv](https://docs.astral.sh/uv/) |
| **Squad CLI** | The 8-role Squad (Implement) | `npm i -g @bradygaster/squad-cli` |

> **Squad is experimental (alpha).** The Implement lab was validated against **squad v0.9.1** (`@bradygaster/squad-cli`). Commands and output may drift in newer releases — if something looks different, trust the live tool over the script.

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

The deploy uses Azure Container Apps, Container Registry, Static Web Apps, Log Analytics, and Application Insights. Their resource providers must be registered on your subscription. `scripts/preflight.sh` does this for you, but you can run it manually:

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

## 5. Run the Pre-flight Check

From the repo root:

```bash
./scripts/preflight.sh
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

## 6. Smoke-Test Locally (optional but recommended)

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
./scripts/destroy.sh
```

Budget a few dollars to be safe, and tear down promptly. Log Analytics soft-delete and name collisions can bite if a resource group is left half-deleted.

---

## You're Ready 🎉

When `./scripts/preflight.sh` passes (or, for Plan/Implement only, you have Copilot and the repo), pick a station:

- 🧩 [Plan](labs/01-plan/README.md)
- 🛠️ [Implement](labs/02-implement/README.md)
- 🔧 [Operate](labs/03-sre/README.md)
