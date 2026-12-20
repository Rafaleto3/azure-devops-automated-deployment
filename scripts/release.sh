#!/usr/bin/env bash
# Run after OIDC login and image publication. All changes restricted to a named lab app.
set -euo pipefail
: "${AZURE_RG:?Missing AZURE_RG}" "${CONTAINER_APP:?Missing CONTAINER_APP}" "${ACR_NAME:?Missing ACR_NAME}"
image="${1:?Expected fully qualified image digest}"
expected="${2:?Expected release label}"
[[ "$image" == "$ACR_NAME.azurecr.io/demo@sha256:"* ]]
[[ "${image##*@sha256:}" =~ ^[a-f0-9]{64}$ ]]
[[ "$expected" =~ ^(bootstrap|[a-f0-9]{40}-[0-9]+-[0-9]+)$ ]]
[[ "$AZURE_RG" == rg-azdevops-* && "$CONTAINER_APP" == app-azdevops-* ]]
fqdn=$(az containerapp show -g "$AZURE_RG" -n "$CONTAINER_APP" --query properties.configuration.ingress.fqdn -o tsv)
previous=$(az containerapp show -g "$AZURE_RG" -n "$CONTAINER_APP" --query 'properties.template.containers[0].image' -o tsv)
[[ -n "$fqdn" && -n "$previous" ]]
base="https://$fqdn"
smoke() {
  local want="$1" health version
  for ((i=0;i<30;i++)); do
    health=$(curl -fsS --max-time 10 "$base/api/healthz" 2>/dev/null || true)
    version=$(curl -fsS --max-time 10 "$base/api/version" 2>/dev/null || true)
    if jq -e '.status == "ok"' <<<"$health" >/dev/null 2>&1 && jq -e --arg v "$want" '.version == $v' <<<"$version" >/dev/null 2>&1; then
      return 0
    fi
    sleep 10
  done
  return 1
}
before=$(curl -fsS --retry 3 --max-time 20 "$base/api/version" | jq -er .version)
if az containerapp update -g "$AZURE_RG" -n "$CONTAINER_APP" --image "$image" -o none && smoke "$expected"; then
  echo "Deployment healthy: $expected"
else
  echo "Deployment failed; restoring previous configured image" >&2
  az containerapp update -g "$AZURE_RG" -n "$CONTAINER_APP" --image "$previous" -o none
  smoke "$before" || { echo "Rollback verification failed; inspect revisions immediately" >&2; exit 2; }
  echo "Previous release restored: $before" >&2
  exit 1
fi
