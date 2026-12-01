# Chamado 02 — orion-stg / fake-shop

Triagem por `mcp-server-kubernetes` com `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`.
Contexto: `kind-metacortex`. Ferramentas: `kubectl_get`, `kubectl_describe`. Saídas brutas nesta pasta.

Sintoma: Pod em CrashLoopBackOff / OOMKilled; aplicação cai logo depois de subir.
Evidência: MCP `kubectl_describe pods/fake-shop-59d6cd7df-ntsmz` → Last State Reason `OOMKilled`, Exit 137, `limits.memory: 24Mi`, `requests.memory: 24Mi`.
Causa: 2.1 — limite abaixo de qualquer regime útil; 24Mi é armadilha conhecida de OOM.
Próximo: skill metacortex-manifests — sobe o limit com evidência de consumo (1,5x–2x). Mantém requests e limits obrigatórios.
Não é com você: não remova o limit; não é `kubectl delete po` em loop.
