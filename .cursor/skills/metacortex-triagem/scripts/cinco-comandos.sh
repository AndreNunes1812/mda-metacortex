#!/usr/bin/env bash
# Referência das cinco leituras. O caminho da skill é o MCP
# (triagem_mcp.py), não este wrapper.
# Uso: cinco-comandos.sh <namespace>
set -euo pipefail
NS="${1:?uso: cinco-comandos.sh <namespace>}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl ausente — triar o YAML com scripts/triar.rb" >&2
  exit 2
fi

echo "=== 1. get deploy,po,svc,ep ==="
kubectl get deploy,po,svc,ep -n "$NS" -o wide

echo "=== 2. endpoints (wiki 4.6 — subset some quando não casa) ==="
kubectl get ep -n "$NS" -o yaml

echo "=== 3. labels dos pods ==="
kubectl get po -n "$NS" --show-labels

echo "=== 4. describe pods (OOMKilled, ErrImagePull, probes) ==="
kubectl describe po -n "$NS"

echo "=== 5. events Warning ==="
kubectl get events -n "$NS" --field-selector type=Warning --sort-by=.lastTimestamp
