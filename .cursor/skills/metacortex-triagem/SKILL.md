---
name: metacortex-triagem
description: Faz triagem somente leitura de incidentes Kubernetes no parque Metacortex (503 sem Endpoints, OOMKilled, ImagePullBackOff, probes iguais, privileged, segredo no YAML). Use quando o cluster estiver quebrado, o app não receber tráfego, o plantão pedir diagnóstico, nyx/orion/helio, kube-news, fake-shop ou encontros-tech. Não aplica correção.
---

# Triagem de cluster da Metacortex

Skill nascida do fluxo em `tickets/02-skill-triagem/`. Método curto: cinco comandos (se houver kubectl) ou `triar.rb` no YAML, veredito de quatro linhas, e saber o que **não** é com você.

A correção de manifesto é da skill `metacortex-manifests`. Imagem inexistente é do Loom. Esta skill não dá `kubectl apply`, `edit`, `delete` nem `set image`.

## Fluxo

```
- [ ] 1. Só leitura. Não patch.
- [ ] 2. kubectl? cinco-comandos.sh <ns>. Senão: triar.rb no YAML + loom-tags.txt
- [ ] 3. Um veredito de 4 linhas por incidente, grave primeiro
- [ ] 4. Encaminhar: metacortex-manifests | Loom | time da app
- [ ] 5. Não executar a correção da pior espécie (veja abaixo)
```

### Os cinco comandos (ordem fixa)

Execute, não reescreva:

```bash
bash .cursor/skills/metacortex-triagem/scripts/cinco-comandos.sh <namespace>
```

1. `get deploy,po,svc,ep` — o que está Running e o que não tem endpoint
2. `get ep -o yaml` — wiki 4.6: sem subset, o campo some; não vem `[]`
3. `get po --show-labels` — comparar com o seletor do Service
4. `describe po` — OOMKilled, ErrImagePull, falha de probe
5. `events Warning`

Sem kubectl: esta máquina do desafio não tinha cluster. O fluxo executado foi o YAML plantado.

```bash
ruby .cursor/skills/metacortex-triagem/scripts/triar.rb manifesto.yaml tickets/02-skill-triagem/incidentes/loom-tags.txt
```

Não `kubectl get secret`. Não repetir senha se aparecer em log.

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
| Trivy limpo, senha no YAML | ignorar | 3.3 — Trivy muitas vezes não vê. `triar.rb` / revisão da casa vê |

## Relação com a skill de manifests

- **metacortex-triagem** responde "por que o plantão foi acordado?"
- **metacortex-manifests** responde "qual YAML aterra no Construct?"

Se o achado é 1.4 / 2.1 / 3.x no manifesto, o próximo passo **nomeia** `metacortex-manifests` e para. Não gere YAML aqui.

## Incidentes já executados

| ID | Fixture | Achado |
|----|---------|--------|
| 01 | `tickets/02-skill-triagem/incidentes/01-seletor.yaml` | 503, seletor `kubenews` ≠ pod |
| 02 | `.../02-oom-24mi.yaml` | OOM 24Mi no fake-shop |
| 03 | `.../03-imagem-ausente.yaml` | tag `2.4.0` fora do Loom |
| — | `01-padrao-manifests/entradas/manifesto-barrado.yaml` | latest + docker.io, probes iguais, privileged, seletor, senha |

Medição das duas skills: `tickets/02-skill-triagem/medicao.md`.
