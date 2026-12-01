# TRD — Dashboard

## ADR-1 — Somente leitura, com prova no build

**Decisão:** nenhum endpoint de mutação; `assert-readonly.sh` recusa verbos kubectl de escrita e handlers POST.  
**Consequência:** “somente leitura” não é um comentário no README.

## ADR-2 — Skills como subprocesso

**Decisão:** o dashboard chama `verificar.rb` e `triar.rb`. Não reimplementa o wiki.  
**Consequência:** depende dos Tickets 01 e 02 de verdade.

## ADR-3 — Contexto corrente do kubeconfig

**Decisão:** `kube.py` lê `current-context` do kubeconfig e lista pods, deployments, services e eventos via `kubectl get` (somente leitura).  
**Consequência:** a tela mostra o cluster do plantão, não quatro YAMLs fixos. Sem kubeconfig, listas vazias.

## ADR-4 — HTML estático + http.server da stdlib

**Decisão:** Python 3 stdlib, sem npm.  
**Consequência:** primeiro `pip/npm` não acontece; a spec veio antes.
