#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

$RequiredProviders = @(
    'Microsoft.App'
    'Microsoft.OperationalInsights'
    'Microsoft.Insights'
    'Microsoft.ContainerRegistry'
    'Microsoft.Web'
)

$RequiredTools = @(
    'docker'
    'node'
    'npm'
    'python3.12'
    'uv'
)

function Write-Section($Message) {
    Write-Host ''
    Write-Host "==> $Message"
}

function Assert-Command($CommandName) {
    if (-not (Get-Command $CommandName -ErrorAction SilentlyContinue)) {
        Write-Error "Missing required command: $CommandName"
        exit 1
    }
}

Write-Section 'Checking Azure CLI login and active subscription'
Assert-Command az

az account show 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Error 'Azure CLI is not logged in. Run: az login'
    exit 1
}

az account show --query '{subscription:name, subscriptionId:id, tenantId:tenantId}' -o table

$subscriptionId = az account show --query id -o tsv
if ([string]::IsNullOrWhiteSpace($subscriptionId)) {
    Write-Error 'Azure CLI did not return an active subscription id.'
    exit 1
}

Write-Section 'Registering required Azure resource providers'
foreach ($namespace in $RequiredProviders) {
    $registrationState = az provider show --namespace $namespace --query registrationState -o tsv 2>$null
    if ($registrationState -eq 'Registered') {
        Write-Host "$namespace already registered."
    }
    else {
        Write-Host "Registering $namespace..."
        az provider register --namespace $namespace --wait | Out-Null
        Write-Host "$namespace registered."
    }
}

Write-Section 'Checking GitHub CLI authentication'
Assert-Command gh

gh auth status 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Error 'GitHub CLI is not authenticated. Run: gh auth login'
    exit 1
}

Write-Host 'GitHub CLI authentication OK.'

Write-Section 'Checking Copilot coding agent prerequisites'
$repoSlug = gh repo view --json nameWithOwner --jq .nameWithOwner 2>$null
if ([string]::IsNullOrWhiteSpace($repoSlug)) {
    Write-Error 'Could not resolve the current GitHub repository. Run this inside the cloned workshop repo.'
    exit 1
}
Write-Host "Repository: $repoSlug"
gh api "repos/$repoSlug" 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Error "Cannot reach $repoSlug via the GitHub API. Check your gh auth scopes (need repo access)."
    exit 1
}
Write-Host 'Copilot coding agent must be enabled for this repo. Verify at:'
Write-Host "  https://github.com/$repoSlug/settings/copilot/coding_agent"
Write-Host 'The Squad `.squad/` directory is validated for structure by `squad doctor` below.'
Write-Host '(Model availability is not checked by doctor; Squad falls back to a fast model if one is unavailable.)'

Write-Section 'Checking local developer tools'
foreach ($tool in $RequiredTools) {
    Assert-Command $tool
    $versionOutput = (& $tool --version 2>$null | Select-Object -First 1)
    if ([string]::IsNullOrWhiteSpace($versionOutput)) {
        $versionOutput = 'version unavailable'
    }
    Write-Host "$tool found: $versionOutput"
}

docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Error 'Docker CLI is installed, but the Docker daemon is not reachable.'
    exit 1
}

Write-Section 'Running Squad health check'
Assert-Command squad
squad doctor

Write-Section 'Preflight complete'
Write-Host 'Run this script the day before the workshop so provider registration, auth, Docker, models, and Squad setup are ready.'
