#!/usr/bin/env bash
# Planta os três chamados no cluster kind. Não é a skill de triagem.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLUSTER="${CLUSTER:-metacortex}"

if ! command -v kind >/dev/null || ! command -v kubectl >/dev/null; then
  echo "kind e kubectl são necessários para plantar os chamados" >&2
  exit 1
fi

if ! kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  kind create cluster --name "$CLUSTER"
fi
kubectl config use-context "kind-${CLUSTER}"

echo "== imagens locais (Loom de laboratório) =="
docker build -t registry.metacortex.io/nyx/kube-news:1.0.0 "$ROOT/cluster/images/http-stub"
docker build -t registry.metacortex.io/orion/fake-shop:1.2.0 "$ROOT/cluster/images/oom-stub"
kind load docker-image registry.metacortex.io/nyx/kube-news:1.0.0 --name "$CLUSTER"
kind load docker-image registry.metacortex.io/orion/fake-shop:1.2.0 --name "$CLUSTER"
# 2.4.0 de propósito NÃO é carregada — ErrImagePull do chamado 03.

echo "== namespaces e secrets (sem valor de produção) =="
kubectl create namespace nyx-prod --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace orion-stg --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace helio-dev --dry-run=client -o yaml | kubectl apply -f -
kubectl -n nyx-prod create secret generic kube-news-db --from-literal=password=lab --dry-run=client -o yaml | kubectl apply -f -
kubectl -n orion-stg create secret generic fake-shop-db --from-literal=url=postgres://lab --dry-run=client -o yaml | kubectl apply -f -
kubectl -n helio-dev create secret generic encontros-tech-db --from-literal=url=postgres://lab --dry-run=client -o yaml | kubectl apply -f -

echo "== três chamados =="
kubectl apply -f "$ROOT/incidentes/01-seletor.yaml"
kubectl apply -f "$ROOT/incidentes/02-oom-24mi.yaml"
kubectl apply -f "$ROOT/incidentes/03-imagem-ausente.yaml"

echo "contexto corrente: $(kubectl config current-context)"
echo "aguarde pods (OOM e ImagePull levam alguns segundos)"
kubectl get po -A --field-selector=metadata.namespace!=kube-system
