#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

$RootDir = Split-Path -Parent $PSScriptRoot
$ResourceGroup = if ($env:RESOURCE_GROUP) { $env:RESOURCE_GROUP } else { 'rg-sdlc-workshop' }
$Location = if ($env:LOCATION) { $env:LOCATION } else { 'westeurope' }
$NamePrefix = if ($env:NAME_PREFIX) { $env:NAME_PREFIX } else { 'sdlcworkshop' }
$StaticWebAppLocation = if ($env:STATIC_WEB_APP_LOCATION) { $env:STATIC_WEB_APP_LOCATION } else { 'westeurope' }
$ImageRepository = if ($env:IMAGE_REPOSITORY) { $env:IMAGE_REPOSITORY } else { 'todo-backend' }
$BuildSha = (git -C $RootDir rev-parse HEAD).Trim()
$BicepFile = Join-Path $RootDir 'infra/main.bicep'
$BackendDir = Join-Path $RootDir 'app/backend'
$FrontendDir = Join-Path $RootDir 'app/frontend'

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

function Assert-LastExitCode($Message) {
    if ($LASTEXITCODE -ne 0) {
        Write-Error $Message
        exit 1
    }
}

Assert-Command az
Assert-Command docker
Assert-Command git
Assert-Command npm
Assert-Command node

Write-Log 'Ensuring Azure resource group exists'
az group create --name $ResourceGroup --location $Location --tags workshop=sdlc | Out-Null
Assert-LastExitCode 'Failed to create or update the resource group.'

Write-Log 'Bootstrapping infrastructure so Azure Container Registry exists'
az deployment group create `
    --name infra-bootstrap `
    --resource-group $ResourceGroup `
    --template-file $BicepFile `
    --parameters location=$Location namePrefix=$NamePrefix staticWebAppLocation=$StaticWebAppLocation buildSha=$BuildSha frontendOrigin='*' `
    | Out-Null
Assert-LastExitCode 'Bootstrap deployment failed.'

$AcrLoginServer = az deployment group show `
    --name infra-bootstrap `
    --resource-group $ResourceGroup `
    --query properties.outputs.acrLoginServer.value `
    -o tsv

if ([string]::IsNullOrWhiteSpace($AcrLoginServer)) {
    Write-Error 'Bicep deployment did not return acrLoginServer.'
    exit 1
}

$AcrName = $AcrLoginServer.Split('.')[0]
$BackendImage = "$AcrLoginServer/${ImageRepository}:$BuildSha"

Write-Log "Building backend image $BackendImage"
docker build `
    --build-arg BUILD_SHA=$BuildSha `
    --tag $BackendImage `
    $BackendDir
Assert-LastExitCode 'docker build failed.'

Write-Log 'Pushing backend image to Azure Container Registry'
az acr login --name $AcrName | Out-Null
Assert-LastExitCode 'az acr login failed.'
docker push $BackendImage
Assert-LastExitCode 'docker push failed.'

Write-Log 'Deploying infrastructure with the workshop backend image'
$FrontendOriginParam = if ($env:FRONTEND_ORIGIN) { $env:FRONTEND_ORIGIN } else { '*' }
az deployment group create `
    --name infra `
    --resource-group $ResourceGroup `
    --template-file $BicepFile `
    --parameters location=$Location namePrefix=$NamePrefix staticWebAppLocation=$StaticWebAppLocation backendImage=$BackendImage buildSha=$BuildSha frontendOrigin=$FrontendOriginParam `
    | Out-Null
Assert-LastExitCode 'Infrastructure deployment failed.'

$BackendUrl = az deployment group show `
    --name infra `
    --resource-group $ResourceGroup `
    --query properties.outputs.backendUrl.value `
    -o tsv
if ([string]::IsNullOrWhiteSpace($BackendUrl)) {
    Write-Error 'Deployment did not return a backend URL.'
    exit 1
}

$SwaUrl = az deployment group show `
    --name infra `
    --resource-group $ResourceGroup `
    --query properties.outputs.swaUrl.value `
    -o tsv
if ([string]::IsNullOrWhiteSpace($SwaUrl)) {
    Write-Error 'Deployment did not return a Static Web App URL.'
    exit 1
}

if ([string]::IsNullOrWhiteSpace($env:FRONTEND_ORIGIN)) {
    $FrontendOrigin = $SwaUrl
    Write-Log "Updating backend CORS origin to $FrontendOrigin"
    az deployment group create `
        --name infra `
        --resource-group $ResourceGroup `
        --template-file $BicepFile `
        --parameters location=$Location namePrefix=$NamePrefix staticWebAppLocation=$StaticWebAppLocation backendImage=$BackendImage buildSha=$BuildSha frontendOrigin=$FrontendOrigin `
        | Out-Null
    Assert-LastExitCode 'CORS update deployment failed.'
}

Write-Log "Building frontend against $BackendUrl"
Push-Location $FrontendDir
try {
    npm ci
    Assert-LastExitCode 'npm ci failed.'
    $env:VITE_API_BASE_URL = $BackendUrl
    npm run build
    Assert-LastExitCode 'npm run build failed.'
}
finally {
    Pop-Location
}

$SwaName = az staticwebapp list `
    --resource-group $ResourceGroup `
    --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].name | [0]" `
    -o tsv

if ([string]::IsNullOrWhiteSpace($SwaName)) {
    Write-Error 'Could not find a Static Web App tagged workshop=sdlc and component=frontend.'
    exit 1
}

$SwaToken = az staticwebapp secrets list `
    --name $SwaName `
    --resource-group $ResourceGroup `
    --query properties.apiKey `
    -o tsv

if ([string]::IsNullOrWhiteSpace($SwaToken)) {
    Write-Error 'Could not read the Static Web App deployment token.'
    exit 1
}

Write-Log 'Deploying frontend to Azure Static Web Apps'
npm exec --yes --package '@azure/static-web-apps-cli@latest' -- swa deploy "$FrontendDir/dist" `
    --deployment-token $SwaToken `
    --env production
Assert-LastExitCode 'Static Web Apps deployment failed.'

Write-Host ''
Write-Host 'Deployment complete.'
Write-Host "Backend: $BackendUrl"
Write-Host "Frontend: $SwaUrl"
Write-Host "Build SHA: $BuildSha"
