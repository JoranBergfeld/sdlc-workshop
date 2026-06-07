#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"
IMAGE_REPOSITORY="${IMAGE_REPOSITORY:-todo-backend}"
# Defaults to the current HEAD. During the Operate loop HEAD may be the broken
# commit, so pass GOOD_BUILD_SHA (or GOOD_IMAGE) to roll back to a known-good build.
GOOD_BUILD_SHA="${GOOD_BUILD_SHA:-$(git -C "$ROOT_DIR" rev-parse HEAD)}"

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
require_command git

log "Resolving Azure resources"
ACR_LOGIN_SERVER=$(az acr list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc'].loginServer | [0]" \
  -o tsv)

APP_NAME=$(az containerapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='backend'].name | [0]" \
  -o tsv)

SWA_HOSTNAME=$(az staticwebapp list \
  --resource-group "$RESOURCE_GROUP" \
  --query "[?tags.workshop=='sdlc' && tags.component=='frontend'].defaultHostname | [0]" \
  -o tsv)

if [[ -z "$ACR_LOGIN_SERVER" ]]; then
  printf 'Could not find an Azure Container Registry tagged workshop=sdlc in %s.\n' "$RESOURCE_GROUP" >&2
  exit 1
fi

if [[ -z "$APP_NAME" ]]; then
  printf 'Could not find an Azure Container Apps backend tagged workshop=sdlc in %s.\n' "$RESOURCE_GROUP" >&2
  exit 1
fi

if [[ -z "${FRONTEND_ORIGIN:-}" ]]; then
  if [[ -n "$SWA_HOSTNAME" ]]; then
    FRONTEND_ORIGIN="https://$SWA_HOSTNAME"
  else
    FRONTEND_ORIGIN='*'
  fi
fi

GOOD_IMAGE="${GOOD_IMAGE:-$ACR_LOGIN_SERVER/$IMAGE_REPOSITORY:$GOOD_BUILD_SHA}"

log "Redeploying known-good backend image $GOOD_IMAGE"
az containerapp update \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --image "$GOOD_IMAGE" \
  --set-env-vars BUILD_SHA="$GOOD_BUILD_SHA" FRONTEND_ORIGIN="$FRONTEND_ORIGIN" \
  >/dev/null

ACTIVE_REVISION=$(az containerapp revision list \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --query "[?properties.active].name | [0]" \
  -o tsv)

if [[ -z "$ACTIVE_REVISION" ]]; then
  printf 'Could not resolve an active revision for %s.\n' "$APP_NAME" >&2
  exit 1
fi

log "Restarting active revision to reseed in-memory app state"
az containerapp revision restart \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --revision "$ACTIVE_REVISION" \
  >/dev/null

printf '\nReset complete.\nBackend app: %s\nImage: %s\nRevision restarted: %s\n' "$APP_NAME" "$GOOD_IMAGE" "$ACTIVE_REVISION"
