# Chamado 03 — helio-dev / encontros-tech

Triagem por `mcp-server-kubernetes` com `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`.
Contexto: `kind-metacortex`. Ferramentas: `kubectl_get`, `kubectl_describe`. Saídas brutas nesta pasta.

Sintoma: Pod Pending / ErrImagePull / ImagePullBackOff. Release anunciou tag que o registry não tem.
Evidência: MCP `kubectl_get pods` → status `ImagePullBackOff`. MCP `kubectl_describe` → image `registry.metacortex.io/helio/encontros-tech:2.4.0`; evento Failed: lookup `registry.metacortex.io` / tag `2.4.0`. Loom local só publicou `1.0.0` (nyx) e `1.2.0` (orion) — `2.4.0` não foi carregada de propósito.
Causa: tag inexistente no Loom — não é falha da aplicação nem de seletor.
Próximo: Loom constrói e publica a tag. Plantão não inventa outra registry.
Não é com você: não `kubectl set image` para Docker Hub; não use `:latest`.
