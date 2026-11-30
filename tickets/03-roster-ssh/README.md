# Ticket 03 — Roster (inventário e drift por SSH)

Spec: [`brainstorm.md`](brainstorm.md), [`prd.md`](prd.md), [`trd.md`](trd.md). OpenSpec: `openspec/changes/add-roster-ssh-inventory/`.

```bash
./bin/roster inventory
./bin/roster drift          # exit 1 se houver drift
./bin/roster audit-script
ruby test/roster_test.rb
```

Transporte padrão: `fixture` (esta máquina não tem as VMs do Construct). SSH: `ROSTER_TRANSPORT=ssh` e `ROSTER_SSH_KEY` fora do Git.
