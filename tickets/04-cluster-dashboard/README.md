# Ticket 04 — Dashboard de leitura do cluster

Lê o **kubeconfig** (`current-context`) e lista pods, deployments, services e eventos Warning. Não usa YAML fixo do T01/T02.

```bash
python3 test/test_dashboard.py
bash scripts/assert-readonly.sh
python3 src/server.py   # http://127.0.0.1:8765
```

POST/PUT/PATCH/DELETE → 405. Sem mutação no cluster.
