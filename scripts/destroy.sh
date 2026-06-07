#!/usr/bin/env bash
set -euo pipefail

RESOURCE_GROUP="${RESOURCE_GROUP:-rg-sdlc-workshop}"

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

log "Deleting resource group $RESOURCE_GROUP"
if az group show --name "$RESOURCE_GROUP" >/dev/null 2>&1; then
  az group delete --name "$RESOURCE_GROUP" --yes --no-wait
  az group wait --name "$RESOURCE_GROUP" --deleted || true
else
  printf 'Resource group %s does not exist.\n' "$RESOURCE_GROUP"
fi

log "Listing leftover resources tagged workshop=sdlc (subscription-wide)"
# NOTE: this sweep is intentionally subscription-wide to catch resources that
# leaked outside $RESOURCE_GROUP. In a shared subscription it will also match
# other workshop=sdlc instances — review the table below before it deletes.
az resource list \
  --tag workshop=sdlc \
  --query "[].{name:name,type:type,resourceGroup:resourceGroup,id:id}" \
  -o table

leftover_ids=$(az resource list --tag workshop=sdlc --query "[].id" -o tsv)

if [[ -z "$leftover_ids" ]]; then
  printf 'No tagged leftovers found.\n'
  exit 0
fi

log "Deleting tagged leftovers"
while IFS= read -r resource_id; do
  if [[ -z "$resource_id" ]]; then
    continue
  fi

  printf 'Deleting %s\n' "$resource_id"
  if ! az resource delete --ids "$resource_id"; then
    printf 'Failed to delete %s. Inspect it manually in the Azure portal.\n' "$resource_id" >&2
  fi
done <<< "$leftover_ids"

printf '\nDestroy complete.\n'
