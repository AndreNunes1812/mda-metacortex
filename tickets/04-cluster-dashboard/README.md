# Ticket 04 — Dashboard de leitura do cluster

Depende das skills T01 e T02. Spec: [`brainstorm.md`](brainstorm.md), [`prd.md`](prd.md), [`trd.md`](trd.md).

```bash
python3 test/test_dashboard.py
bash scripts/assert-readonly.sh
python3 src/server.py   # http://127.0.0.1:8765
```

POST/PUT/PATCH/DELETE → 405. Sem mutação no cluster.

Validado no browser em `http://127.0.0.1:8765`: kube-news limpo; seletor 503; fake-shop OOM 24Mi; encontros-tech tag fora do Loom.
