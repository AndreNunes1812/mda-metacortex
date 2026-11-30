# Change: add-roster-ssh-inventory

## Why

O Roster manual mente. Plataforma precisa de inventário e drift das VMs que o Construct já entregou, sem instalar agente e sem remediar.

## What Changes

- CLI `roster` com `inventory` e `drift`
- Catálogo desejado + transporte SSH/fixture
- Script remoto somente leitura

## Capabilities

### New Capabilities

- `roster-inventory`: coletar e comparar estado desejado vs observado das VMs do parque

## Impact

- Pasta `tickets/03-roster-ssh/`
- Nenhuma API de cluster (Ticket 04)
