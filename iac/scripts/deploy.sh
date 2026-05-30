#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 <resource-group> <location> <parameters-file>"
  exit 1
fi

RG_NAME="$1"
LOCATION="$2"
PARAM_FILE="$3"

az group create --name "$RG_NAME" --location "$LOCATION"

az deployment group create \
  --resource-group "$RG_NAME" \
  --template-file "$(dirname "$0")/../main.bicep" \
  --parameters "@$PARAM_FILE"
