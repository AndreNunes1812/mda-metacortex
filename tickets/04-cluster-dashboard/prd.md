# PRD — Dashboard de leitura do cluster

## Problema

Skills T01 e T02 existem no Git. O plantão ainda não tem uma tela que mostre conformidade e triagem juntas.

## Dependências

- Ticket 01: `verificar.rb` + manifesto kube-news.
- Ticket 02: `triar.rb` + incidentes plantados + loom-tags.

## O que entra

- Página única: workloads, conformidade (T01), triagem (T02).
- API somente GET.
- Guardrail de escrita no código.

## O que não entra

- Login SSO (fora do desafio).
- Botão “aplicar manifesto” / “restart pod”.
- Métricas Prometheus ao vivo.

## Critérios de aceite

1. Abrir o dashboard mostra kube-news (nyx-prod) como sem incidente de triagem e verificar.rb ok.
2. Os três incidentes do T02 aparecem (seletor, OOM 24Mi, tag ausente).
3. Requisição POST à API responde 405.
4. `scripts/assert-readonly.sh` passa no código do dashboard e falha se alguém colar `kubectl apply`.
5. Sem cluster local, a tela ainda funciona (fixtures T01/T02).
