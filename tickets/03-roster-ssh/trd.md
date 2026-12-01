# TRD — Roster

## ADR-1 — SSH em vez de agente

**Contexto:** Construct já entrega acesso SSH às VMs do cliente.  
**Decisão:** observado entra por `ssh BatchMode` + script de leitura.  
**Consequência:** host inacessível vira drift de conectividade, não crash da CLI.

## ADR-2 — Transporte fixture

**Contexto:** este workspace tem Docker, não tem as VMs do parque.  
**Decisão:** `ROSTER_TRANSPORT=fixture|ssh`. Fixture lê JSON versionado em `fixtures/`.  
**Consequência:** CI e o desafio validam drift sem rede. SSH fica para o Construct.

## ADR-3 — Catálogo YAML é o Roster

**Contexto:** a página manual vira Git.  
**Decisão:** `catalog/hosts.yaml` é a fonte do desejado.  
**Consequência:** drift é diff estruturado, não scraping de wiki.

## ADR-5 — Onze regras CIS 5.2, veredito tri-estado

**Decisão:** o produto do Roster é `roster baseline` sobre CIS 5.2.1–5.2.11. Ausência de evidência é `nao_verificado`, nunca `conforme`.  
**Consequência:** hostname/kernel sozinhos não fecham o ticket.

## ADR-4 — Sem remediação

**Contexto:** Ansible “corrigiria” o kernel.  
**Decisão:** a CLI só reporta. Exit code 1 = tem drift.  
**Consequência:** plantão decide; a ferramenta não instala pacote.
