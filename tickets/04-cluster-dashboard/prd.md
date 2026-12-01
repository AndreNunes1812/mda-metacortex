# PRD — Dashboard de leitura do cluster

## Problema

Skills T01 e T02 existem no Git. O plantão ainda não tem uma tela que mostre conformidade e triagem juntas.

## Dependências

- Ticket 01: `verificar.rb` + manifesto kube-news.
- Ticket 02: `triar.rb` + incidentes plantados + loom-tags.

## O que entra

- Página que lê o **contexto corrente do kubeconfig**.
- Tabelas de pods, deployments, services e eventos Warning.
- API somente GET.
- Guardrail de escrita no código.

## O que não entra

- Login SSO (fora do desafio).
- Botão “aplicar manifesto” / “restart pod”.
- Métricas Prometheus ao vivo.

## Critérios de aceite

1. O snapshot declara `fonte: kubeconfig` e o `current-context`.
2. Com cluster no contexto, a tela lista pods, deployments, services e eventos — não quatro YAMLs fixos.
3. Requisição POST à API responde 405.
4. `scripts/assert-readonly.sh` passa no código do dashboard e falha se alguém colar `kubectl apply`.
5. Sem kubeconfig, a API devolve listas vazias e o erro do contexto — não inventa workload.
