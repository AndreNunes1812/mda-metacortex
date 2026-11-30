# Design — cluster-dashboard

`server.py` (stdlib): GET `/`, GET `/api/snapshot`, resto 405.

`snapshot.py` dispara Ruby nas skills, agrega JSON: workloads, compliance, triage.

UI: um HTML no mesmo processo, português, cartões por gravidade.

`scripts/assert-readonly.sh` no diretório do ticket.
