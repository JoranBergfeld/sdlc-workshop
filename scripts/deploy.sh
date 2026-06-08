#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"
LOCATION="${LOCATION:-westeurope}"
NAME_PREFIX="${NAME_PREFIX:-sdlcworkshop}"
STATIC_WEB_APP_LOCATION="${STATIC_WEB_APP_LOCATION:-westeurope}"
IMAGE_REPOSITORY="${IMAGE_REPOSITORY:-todo-backend}"
BUILD_SHA=$(git -C "$ROOT_DIR" rev-parse HEAD)
BICEP_FILE="$ROOT_DIR/infra/main.bicep"
BACKEND_DIR="$ROOT_DIR/app/backend"
FRONTEND_DIR="$ROOT_DIR/app/frontend"

log() {
  printf '\n==> %s\n' "$1"
}

require_command() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$command_name" >&2
    exit 1
  fi
}

require_command az
require_command docker
require_command git
require_command npm
require_command node

log "Ensuring Azure resource group exists"
az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --tags workshop=sdlc >/dev/null

log "Bootstrapping infrastructure so Azure Container Registry exists"
az deployment group create \
  --name infra-bootstrap \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$BICEP_FILE" \
  --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" staticWebAppLocation="$STATIC_WEB_APP_LOCATION" buildSha="$BUILD_SHA" frontendOrigin='*' \
  >/dev/null

ACR_LOGIN_SERVER=$(az deployment group show \
  --name infra-bootstrap \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.acrLoginServer.value \
  -o tsv)

if [[ -z "$ACR_LOGIN_SERVER" ]]; then
  printf 'Bicep deployment did not return acrLoginServer.\n' >&2
  exit 1
fi

ACR_NAME=${ACR_LOGIN_SERVER%%.*}
BACKEND_IMAGE="$ACR_LOGIN_SERVER/$IMAGE_REPOSITORY:$BUILD_SHA"

log "Building backend image $BACKEND_IMAGE"
docker build \
  --build-arg BUILD_SHA="$BUILD_SHA" \
  --tag "$BACKEND_IMAGE" \
  "$BACKEND_DIR"

log "Pushing backend image to Azure Container Registry"
az acr login --name "$ACR_NAME" >/dev/null
docker push "$BACKEND_IMAGE"

log "Deploying infrastructure with the workshop backend image"
az deployment group create \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$BICEP_FILE" \
  --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" staticWebAppLocation="$STATIC_WEB_APP_LOCATION" backendImage="$BACKEND_IMAGE" buildSha="$BUILD_SHA" frontendOrigin="${FRONTEND_ORIGIN:-*}" \
  >/dev/null

BACKEND_URL=$(az deployment group show \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.backendUrl.value \
  -o tsv)
if [[ -z "$BACKEND_URL" ]]; then
  printf 'Deployment did not return a backend URL.\n' >&2
  exit 1
fi

SWA_URL=$(az deployment group show \
  --name infra \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.outputs.swaUrl.value \
  -o tsv)
if [[ -z "$SWA_URL" ]]; then
  printf 'Deployment did not return a Static Web App URL.\n' >&2
  exit 1
fi

if [[ -z "${FRONTEND_ORIGIN:-}" ]]; then
  FRONTEND_ORIGIN="$SWA_URL"
  log "Updating backend CORS origin to $FRONTEND_ORIGIN"
  az deployment group create \
    --name infra \
    --resource-group "$RESOURCE_GROUP" \
    --template-file "$BICEP_FILE" \
    --parameters location="$LOCATION" namePrefix="$NAME_PREFIX" staticWebAppLocation="$STATIC_WEB_APP_LOCATION" backendImage="$BACKEND_IMAGE" buildSha="$BUILD_SHA" frontendOrigin="$FRONTEND_ORIGIN" \
    >/dev/null
fi

log "Building frontend against $BACKEND_URL"
(
  cd "$FRONTEND_DIR"
  npm ci
  VITE_API_BASE_URL="$BACKEND_URL" npm run build
)

SWA_NAME=$(az staticwebapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].name | [0]" \
  -o tsv)

if [[ -z "$SWA_NAME" ]]; then
  printf 'Could not find a Static Web App tagged workshop=sdlc and component=frontend.\n' >&2
  exit 1
fi

SWA_TOKEN=$(az staticwebapp secrets list \
  --name "$SWA_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --query properties.apiKey \
  -o tsv)

if [[ -z "$SWA_TOKEN" ]]; then
  printf 'Could not read the Static Web App deployment token.\n' >&2
  exit 1
fi

log "Deploying frontend to Azure Static Web Apps"
npm exec --yes --package @azure/static-web-apps-cli@latest -- swa deploy "$FRONTEND_DIR/dist" \
  --deployment-token "$SWA_TOKEN" \
  --env production

printf '\nDeployment complete.\nBackend: %s\nFrontend: %s\nBuild SHA: %s\n' "$BACKEND_URL" "$SWA_URL" "$BUILD_SHA"
