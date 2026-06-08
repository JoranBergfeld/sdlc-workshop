#!/usr/bin/env bash
set -euo pipefail

required_providers=(
  Microsoft.App
  Microsoft.OperationalInsights
  Microsoft.Insights
  Microsoft.ContainerRegistry
  Microsoft.Web
)

required_tools=(
  docker
  node
  npm
  python3.12
  uv
)

print_section() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

print_section "Checking Azure CLI login and active subscription"
require_command az

if ! az account show >/dev/null 2>&1; then
  printf 'Azure CLI is not logged in. Run: az login\n' >&2
  exit 1
fi

az account show --query "{subscription:name, subscriptionId:id, tenantId:tenantId}" -o table

subscription_id=$(az account show --query id -o tsv)
if [[ -z "$subscription_id" ]]; then
  printf 'Azure CLI did not return an active subscription id.\n' >&2
  exit 1
fi

print_section "Registering required Azure resource providers"
for namespace in "${required_providers[@]}"; do
  registration_state=$(az provider show --namespace "$namespace" --query registrationState -o tsv 2>/dev/null || true)

  if [[ "$registration_state" == "Registered" ]]; then
    printf '%s already registered.\n' "$namespace"
  else
    printf 'Registering %s...\n' "$namespace"
    az provider register --namespace "$namespace" --wait >/dev/null
    printf '%s registered.\n' "$namespace"
  fi
done

print_section "Checking GitHub CLI authentication"
require_command gh

if ! gh auth status >/dev/null 2>&1; then
  printf 'GitHub CLI is not authenticated. Run: gh auth login\n' >&2
  exit 1
fi

printf 'GitHub CLI authentication OK.\n'

print_section "Checking Copilot coding agent prerequisites"
repo_slug=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)
if [[ -z "$repo_slug" ]]; then
  printf 'Could not resolve the current GitHub repository. Run this inside the cloned workshop repo.\n' >&2
  exit 1
fi
printf 'Repository: %s\n' "$repo_slug"
if ! gh api "repos/$repo_slug" >/dev/null 2>&1; then
  printf 'Cannot reach %s via the GitHub API. Check your gh auth scopes (need repo access).\n' "$repo_slug" >&2
  exit 1
fi
printf 'Copilot coding agent must be enabled for this repo. Verify at:\n'
printf '  https://github.com/%s/settings/copilot/coding_agent\n' "$repo_slug"
printf 'The Squad `.squad/` directory is validated for structure by `squad doctor` below.\n'
printf '(Model availability is not checked by doctor; Squad falls back to a fast model if one is unavailable.)\n'

print_section "Checking local developer tools"
for tool in "${required_tools[@]}"; do
  require_command "$tool"
  version_output=$("$tool" --version 2>/dev/null | head -n 1 || true)
  printf '%s found: %s\n' "$tool" "${version_output:-version unavailable}"
done

if ! docker info >/dev/null 2>&1; then
  printf 'Docker CLI is installed, but the Docker daemon is not reachable.\n' >&2
  exit 1
fi

print_section "Running Squad health check"
require_command squad
squad doctor

print_section "Preflight complete"
printf 'Run this script the day before the workshop so provider registration, auth, Docker, models, and Squad setup are ready.\n'
