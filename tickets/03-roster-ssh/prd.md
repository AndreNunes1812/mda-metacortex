# PRD — Roster (inventário e drift por SSH)

## Problema

Inventário de VM do parque vive numa página manual. Drift (kernel, hostname, pacote) só aparece em incidente.

## Usuário

Plantão e Plataforma. Cliente (nyx, orion, helio) não opera o Roster.

## O que entra

- Catálogo de hosts e coleta observada por SSH (ou fixture).
- **Onze regras de baseline** CIS 5.2.1–5.2.11, cada uma com veredito `conforme`, `desvio` ou `nao_verificado`.
- Relatório `roster baseline` (exit 1 se houver desvio).
- Inventário auxiliar (hostname/OS/kernel).
- Transporte fixture para CI e para este laptop sem VM do Construct.

## O que não entra

- Remediar (apt, reboot, rewrite de hostname).
- Agente permanente na VM.
- UI web (isso é o Ticket 04, e é cluster, não VM).

## Critérios de aceite

1. `roster baseline --transport fixture` avalia **onze** regras por host.
2. Cada regra sai `conforme`, `desvio` ou `nao_verificado`.
3. Host nyx (fixture alinhada) tem 11 `conforme`.
4. Host com PermitRootLogin/MaxAuthTries fora do CIS sai `desvio` e o comando sai 1.
5. Host sem `stat` de sshd_config sai `nao_verificado` nessas regras.
6. O script remoto não contém verbos de escrita.
7. Nenhuma senha, chave PEM ou `.env` no repositório.
