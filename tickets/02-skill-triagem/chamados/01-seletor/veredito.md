# Chamado 01 — nyx-prod / kube-news

Triagem por `mcp-server-kubernetes` com `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`.
Contexto: `kind-metacortex`. Ferramentas: `kubectl_get`, `kubectl_describe`. Saídas brutas nesta pasta.

Sintoma: 503 / timeout. Pods Running; Service sem Endpoints. Quem chama não chega na app.
Evidência: MCP `kubectl_get pods` → dois pods `Running` (`kube-news-6787b876bd-dpf8j`, `…-t4fpw`). MCP `kubectl_get services` → `spec.selector.app: kubenews`. MCP `kubectl_get endpoints` → objeto `kube-news` **sem campo subsets** (wiki 4.6).
Causa: 1.4 — seletor não casa com o pod, caractere por caractere (`kubenews` ≠ `kube-news`).
Próximo: skill metacortex-manifests — igualar selector do Service, matchLabels do Deployment e labels do pod aos quatro rótulos da casa.
Não é com você: não dê `kubectl label` no pod para copiar o typo.
