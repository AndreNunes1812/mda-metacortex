# Fluxo executado — Ticket 02

A skill `.cursor/skills/metacortex-triagem/` empacota **este** fluxo. Não foi escrita de cabeça.

## Ambiente

- Docker ok; **kubectl e kind ausentes**. Não houve cluster nesta máquina.
- Triagem rodou sobre YAML plantado + `triar.rb`. `cinco-comandos.sh nyx-prod` saiu com "kubectl ausente" (prova em `medicao/saidas/t02-kubectl.txt`).

## Incidentes plantados (um defeito cada)

| Fixture | Sintoma de plantão | O que o script viu |
|---------|--------------------|--------------------|
| `incidentes/01-seletor.yaml` | 503 com pods saudáveis | Service `app: kubenews` ≠ labels do pod |
| `incidentes/02-oom-24mi.yaml` | CrashLoop / OOM | `limits.memory: 24Mi` no fake-shop (`orion-stg`) |
| `incidentes/03-imagem-ausente.yaml` | ImagePullBackOff | `encontros-tech:2.4.0` fora de `loom-tags.txt` |

O manifesto barrado do item 01 entrou como caso sujo (vários defeitos de uma vez).

## O que o método evitou

No seletor, a correção que "funciona" é copiar o typo ou etiquetar o pod. Isso fura 1.3/1.4. O veredito manda a skill `metacortex-manifests` alinhar os três lados aos quatro rótulos.

No OOM, a correção que "funciona" é tirar o limit. O veredito proíbe.

Na tag fantasma, a correção que "funciona" é Docker Hub ou `:latest`. O veredito manda o Loom.

## Comandos de verdade desta sessão

```bash
ruby .cursor/skills/metacortex-triagem/scripts/triar.rb \
  tickets/02-skill-triagem/incidentes/01-seletor.yaml \
  tickets/02-skill-triagem/incidentes/loom-tags.txt
# idem 02-oom-24mi.yaml, 03-imagem-ausente.yaml, manifesto-barrado.yaml
# kube-news.yaml da T01 → nenhum incidente
```

Saídas gravadas em `medicao/saidas/`.
