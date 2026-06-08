#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

$ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { 'rg-sdlc-workshop' }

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

Write-Log "Deleting resource group $ResourceGroup"
az group show --name $ResourceGroup 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    az group delete --name $ResourceGroup --yes --no-wait
    az group wait --name $ResourceGroup --deleted 2>$null
}
else {
    Write-Host "Resource group $ResourceGroup does not exist."
}

Write-Log 'Listing leftover resources tagged workshop=sdlc (subscription-wide)'
# NOTE: this sweep is intentionally subscription-wide to catch resources that
# leaked outside $ResourceGroup. In a shared subscription it will also match
# other workshop=sdlc instances — review the table below before it deletes.
az resource list `
    --tag workshop=sdlc `
    --query "[].{name:name,type:type,resourceGroup:resourceGroup,id:id}" `
    -o table

$LeftoverIds = az resource list --tag workshop=sdlc --query "[].id" -o tsv

if ([string]::IsNullOrWhiteSpace($LeftoverIds)) {
    Write-Host 'No tagged leftovers found.'
    exit 0
}

Write-Log 'Deleting tagged leftovers'
foreach ($resourceId in ($LeftoverIds -split "`n")) {
    $trimmedId = $resourceId.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmedId)) {
        continue
    }

    Write-Host "Deleting $trimmedId"
    az resource delete --ids $trimmedId
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Failed to delete $trimmedId. Inspect it manually in the Azure portal."
    }
}

Write-Host ''
Write-Host 'Destroy complete.'
