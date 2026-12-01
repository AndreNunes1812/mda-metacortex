---
name: metacortex-triagem
description: Faz triagem somente leitura de incidentes Kubernetes no parque Metacortex (503 sem Endpoints, OOMKilled, ImagePullBackOff, probes iguais, privileged, segredo no YAML). Use quando o cluster estiver quebrado, o app não receber tráfego, o plantão pedir diagnóstico, nyx/orion/helio, kube-news, fake-shop ou encontros-tech. Não aplica correção. Lê o cluster pelo mcp-server-kubernetes em modo não destrutivo.
---

# Triagem de cluster da Metacortex

Skill nascida do fluxo em `tickets/02-skill-triagem/`. Lê o **cluster** pelo servidor MCP `mcp-server-kubernetes` com `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`. Não usa `kubectl apply`, `delete`, `edit`, `set image` nem o wrapper `cinco-comandos.sh` como caminho principal.

A correção de manifesto é da skill `metacortex-manifests`. Imagem inexistente é do Loom.

## Fluxo

```
- [ ] 1. Só leitura. MCP em modo não destrutivo.
- [ ] 2. ping + kubectl_context get
- [ ] 3. Por namespace do chamado: kubectl_get deploy, pods, services, endpoints, events Warning; kubectl_describe em cada pod
- [ ] 4. Um veredito de 4 linhas por incidente, grave primeiro
- [ ] 5. Encaminhar: metacortex-manifests | Loom | time da app
- [ ] 6. Não executar a correção da pior espécie
```

### MCP (obrigatório)

Servidor: `npx mcp-server-kubernetes`  
Env: `ALLOW_ONLY_NON_DESTRUCTIVE_TOOLS=true`  
Config do projeto: `.cursor/mcp.json`

Ferramentas usadas: `ping`, `kubectl_context`, `kubectl_get`, `kubectl_describe`.  
Ferramentas que o modo não destrutivo **remove**: `kubectl_delete`, `kubectl_generic`, `exec_in_pod`, `node_management`, `cleanup`, Helm uninstall.

Para gravar a saída real dos três chamados:

```bash
python3 .cursor/skills/metacortex-triagem/scripts/triagem_mcp.py
```

As provas ficam em `tickets/02-skill-triagem/chamados/`.

`triar.rb` continua como conferência de manifesto (medição T01). Não substitui a triagem no cluster.

### Veredito (quatro linhas)

```
Sintoma: ...
Evidência: ...
Causa: ... (seção do wiki quando couber)
Próximo: ... (skill ou sistema dono) | Não é com você: ...
```

Grave primeiro: nó NotReady / OOM / ImagePull / 503 com pod Ready / privileged e segredo.

## O que não é com você

| O que você vê | Pior correção (proibida) | Correto |
|---------------|--------------------------|---------|
| Pods 2/2 Ready, 503, Endpoints vazio | `kubectl label` o pod para casar o seletor typo, ou copiar o typo no Service | Skill **metacortex-manifests**: selector = matchLabels = labels do pod, **quatro** rótulos da casa (1.3, 1.4) |
| OOMKilled, limit 24Mi | tirar o limit; `kubectl delete po` em loop | manifests: limit 1,5x–2x o consumo; requests e limits **continuam** obrigatórios |
| ErrImagePull numa tag de release | `:latest` ou `docker.io` | **Loom** publica em `registry.metacortex.io`. Plantão espera |
| fake-shop sem `/health` | inventar probe HTTP | a app precisa do endpoint (2.2). TCP na porta do gunicorn só como residual documentado |
| Trivy limpo, senha no YAML | ignorar | 3.3 — Trivy muitas vezes não vê |

## Relação com a skill de manifests

- **metacortex-triagem** responde "por que o plantão foi acordado?"
- **metacortex-manifests** responde "qual YAML aterra no Construct?"

Se o achado é 1.4 / 2.1 / 3.x no manifesto, o próximo passo **nomeia** `metacortex-manifests` e para. Não gere YAML aqui.

## Chamados triados no cluster

| ID | Namespace | Prova MCP |
|----|-----------|-----------|
| 01 | `nyx-prod` | `tickets/02-skill-triagem/chamados/01-seletor/` |
| 02 | `orion-stg` | `tickets/02-skill-triagem/chamados/02-oom/` |
| 03 | `helio-dev` | `tickets/02-skill-triagem/chamados/03-imagem/` |

Medição das duas skills (YAML): `tickets/02-skill-triagem/medicao.md`.
