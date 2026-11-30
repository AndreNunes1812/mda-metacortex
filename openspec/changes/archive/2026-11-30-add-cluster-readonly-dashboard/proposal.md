# Change: add-cluster-readonly-dashboard

## Why

Plantão precisa ver conformidade (T01) e triagem (T02) numa tela de leitura. Qualquer escrita no cluster fura o contrato.

## What Changes

- Servidor HTTP GET
- Snapshot que invoca as duas skills
- Guardrail `assert-readonly.sh`

## Capabilities

### New Capabilities

- `cluster-dashboard`: visão somente leitura do parque Kubernetes da Metacortex

## Impact

- Depende de `.cursor/skills/metacortex-manifests` e `metacortex-triagem`
- Não altera as skills
