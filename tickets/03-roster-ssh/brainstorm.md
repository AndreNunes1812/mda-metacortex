# Brainstorm — Ticket 03 Roster

## Dor

O Roster é uma página de hosts editada à mão. O Construct já entregou a VM; o que está nela (kernel, pacotes, hostname) ninguém confere a não ser quando o plantão SSH às três da manhã.

## Opções

| Opção | Por que não / sim |
|-------|-------------------|
| Agente em cada VM | Inventa uma frota de daemons. O parque já tem SSH do Construct. |
| Ansible com playbook de correção | Remediar não é o ticket. Drift primeiro. |
| Cloud inventory (AWS SSM) | Parque é gerenciado pela Metacortex, não um único cloud. |
| **CLI SSH somente leitura + catálogo desejado** | Casa com o Construct: o desejado é o que foi provisionado; o observado entra por SSH. |

## Decisões

1. Fonte do desejado = catálogo YAML (a antiga página do Roster, agora versionada).
2. Fonte do observado = script remoto só de leitura, via SSH, ou fixture quando não há VM nesta máquina.
3. A ferramenta **não** aplica correção. Drift vira exit code e relatório.
4. Senha/chave não entram no Git.
