# Fluxo executado — Ticket 02 (refeito após revisão)

A skill não nasceu do `cinco-comandos.sh` nem do YAML estático. Os três chamados foram plantados no cluster `kind-metacortex` e lidos pelo **mcp-server-kubernetes** com `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`.

## Cluster

```bash
bash tickets/02-skill-triagem/cluster/plantar.sh
# contexto: kind-metacortex
```

Imagens `kube-news:1.0.0` e `fake-shop:1.2.0` entram via `kind load`. A tag `encontros-tech:2.4.0` **não** é carregada.

## MCP

`.cursor/mcp.json` aponta para `npx -y mcp-server-kubernetes` com o env não destrutivo. `tools/list` não devolveu `kubectl_delete`, `kubectl_generic`, `exec_in_pod`, `node_management` nem `cleanup`.

```bash
python3 .cursor/skills/metacortex-triagem/scripts/triagem_mcp.py
```

Por chamado: `kubectl_get` deploy, pods, services, endpoints, events Warning; `kubectl_describe` em cada pod. Saída bruta em `chamados/`.

## Vereditos

| Chamado | Namespace | Achado no cluster |
|---------|-----------|-------------------|
| 01 | nyx-prod | pods Running, Service `app: kubenews`, Endpoints sem `subsets` |
| 02 | orion-stg | `OOMKilled` / 24Mi |
| 03 | helio-dev | `ImagePullBackOff` tag `2.4.0` |

Não foi chamado `kubectl_apply` na triagem.
