#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

$RootDir = Split-Path -Parent $PSScriptRoot
$ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { 'rg-sdlc-workshop' }
$ImageRepository = if ($env:IMAGE_REPOSITORY) { $env:IMAGE_REPOSITORY } else { 'todo-backend' }
# Defaults to the current HEAD. During the Operate loop HEAD may be the broken
# commit, so pass GOOD_BUILD_SHA (or GOOD_IMAGE) to roll back to a known-good build.
$GoodBuildSha = if ($env:GOOD_BUILD_SHA) { $env:GOOD_BUILD_SHA } else { (git -C $RootDir rev-parse HEAD).Trim() }

function Write-Log($Message) {
    Write-Host ''
    Write-Host "==> $Message"
}

function Assert-Command($CommandName) {
    if (-not (Get-Command $CommandName -ErrorAction SilentlyContinue)) {
        Write-Error "Missing required command: $CommandName"
        exit 1
    }
}

Assert-Command az
Assert-Command git

Write-Log 'Resolving Azure resources'
$AcrLoginServer = az acr list `
    --resource-group $ResourceGroup `
    --query "[?tags.workshop=='sdlc'].loginServer | [0]" `
    -o tsv

$AppName = az containerapp list `
    --resource-group $ResourceGroup `
    --query "[?tags.workshop=='sdlc' && tags.component=='backend'].name | [0]" `
    -o tsv

$SwaHostname = az staticwebapp list `
    --resource-group $ResourceGroup `
    --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].defaultHostname | [0]" `
    -o tsv

if ([string]::IsNullOrWhiteSpace($AcrLoginServer)) {
    Write-Error "Could not find an Azure Container Registry tagged workshop=sdlc in $ResourceGroup."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($AppName)) {
    Write-Error "Could not find an Azure Container Apps backend tagged workshop=sdlc in $ResourceGroup."
    exit 1
}

if ([string]::IsNullOrWhiteSpace($env:FRONTEND_ORIGIN)) {
    if (-not [string]::IsNullOrWhiteSpace($SwaHostname)) {
        $FrontendOrigin = "https://$SwaHostname"
    }
    else {
        $FrontendOrigin = '*'
    }
}
else {
    $FrontendOrigin = $env:FRONTEND_ORIGIN
}

$GoodImage = if ($env:GOOD_IMAGE) { $env:GOOD_IMAGE } else { "$AcrLoginServer/${ImageRepository}:$GoodBuildSha" }

Write-Log "Redeploying known-good backend image $GoodImage"
az containerapp update `
    --resource-group $ResourceGroup `
    --name $AppName `
    --image $GoodImage `
    --set-env-vars BUILD_SHA=$GoodBuildSha FRONTEND_ORIGIN=$FrontendOrigin `
    | Out-Null

$ActiveRevision = az containerapp revision list `
    --resource-group $ResourceGroup `
    --name $AppName `
    --query "[?properties.active].name | [0]" `
    -o tsv

if ([string]::IsNullOrWhiteSpace($ActiveRevision)) {
    Write-Error "Could not resolve an active revision for $AppName."
    exit 1
}

Write-Log 'Restarting active revision to reseed in-memory app state'
az containerapp revision restart `
    --resource-group $ResourceGroup `
    --name $AppName `
    --revision $ActiveRevision `
    | Out-Null

Write-Host ''
Write-Host 'Reset complete.'
Write-Host "Backend app: $AppName"
Write-Host "Image: $GoodImage"
Write-Host "Revision restarted: $ActiveRevision"
