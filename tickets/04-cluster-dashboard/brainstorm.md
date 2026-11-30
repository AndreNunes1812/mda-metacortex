# Brainstorm — Ticket 04 dashboard

## Dor

Plantão lê cluster no kubectl cru. As skills T01/T02 já sabem o critério da casa; o dashboard precisa **mostrar** isso, não reimplementar nem escrever no cluster.

## Opções

| Opção | Por que não / sim |
|-------|-------------------|
| k9s / kubectl apply no UI | Escrita. Ticket é leitura. |
| SPA React/Vite | npm antes da spec — o desafio proíbe começar pelo código de framework. |
| Grafana | Fora do critério da casa (rótulos, seletor, Loom). |
| **HTTP GET + HTML, skills T01/T02 como subprocesso** | Lê os mesmos YAML/incidentes; guardrail falha o build se aparecer escrita. |

## Decisões

1. Somente GET. POST/PUT/PATCH/DELETE → 405.
2. Fonte: YAML do T01 e incidentes do T02; kubectl se existir (não existe nesta máquina).
3. `verificar.rb` e `triar.rb` não são copiados — são invocados.
4. Script `assert-readonly` quebra se o código do dashboard falar `kubectl apply` etc.
