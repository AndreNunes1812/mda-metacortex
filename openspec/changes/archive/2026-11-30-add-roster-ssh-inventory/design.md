# Design — roster-inventory

Ruby (YAML na stdlib). `bin/roster` despacha. `lib/roster/` carrega catálogo, escolhe transport, monta `HostState`, calcula `Drift`.

SSH: `ssh -o BatchMode=yes -o IdentitiesOnly=yes` + `scripts/observe.sh` via stdin. Sem senha.

Fixture: `fixtures/<id>.json` no mesmo schema do observado.

Saída: tabela TTY e `--json`.
