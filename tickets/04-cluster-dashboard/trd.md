# TRD — Dashboard

## ADR-1 — Somente leitura, com prova no build

**Decisão:** nenhum endpoint de mutação; `assert-readonly.sh` recusa verbos kubectl de escrita e handlers POST.  
**Consequência:** “somente leitura” não é um comentário no README.

## ADR-2 — Skills como subprocesso

**Decisão:** o dashboard chama `verificar.rb` e `triar.rb`. Não reimplementa o wiki.  
**Consequência:** depende dos Tickets 01 e 02 de verdade.

## ADR-3 — Sem cluster, YAML é a fonte

**Decisão:** nesta máquina kubectl não existe; snapshot sai dos manifests T01/T02.  
**Consequência:** a tela do desafio é reproduzível no Git.

## ADR-4 — HTML estático + http.server da stdlib

**Decisão:** Python 3 stdlib, sem npm.  
**Consequência:** primeiro `pip/npm` não acontece; a spec veio antes.
