# Ticket 03 — Roster (inventário e baseline SSH)

Spec: [`brainstorm.md`](brainstorm.md), [`prd.md`](prd.md), [`trd.md`](trd.md).

As **onze regras** são CIS Distribution Independent Linux 5.2.1–5.2.11. Cada uma recebe `conforme`, `desvio` ou `nao_verificado`.

```bash
./bin/roster baseline          # exit 1 se houver desvio
./bin/roster baseline --json
./bin/roster inventory
./bin/roster audit-script
ruby test/roster_test.rb
```

Transporte padrão: `fixture`. SSH: `ROSTER_TRANSPORT=ssh` e `ROSTER_SSH_KEY` fora do Git. `observe.sh` só lê (`sshd -T`, `stat`).
