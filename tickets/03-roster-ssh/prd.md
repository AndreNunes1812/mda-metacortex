# PRD — Roster (inventário e drift por SSH)

## Problema

Inventário de VM do parque vive numa página manual. Drift (kernel, hostname, pacote) só aparece em incidente.

## Usuário

Plantão e Plataforma. Cliente (nyx, orion, helio) não opera o Roster.

## O que entra

- Catálogo de hosts (cliente, ambiente, hostname, OS, kernel, pacotes esperados, alvo SSH).
- Coleta observada por SSH (ou fixture).
- Relatório de inventário (todos os hosts).
- Relatório de drift (desejado ≠ observado), exit 1 se houver drift.
- Transporte fixture para CI e para este laptop sem VM do Construct.

## O que não entra

- Remediar (apt, reboot, rewrite de hostname).
- Agente permanente na VM.
- UI web (isso é o Ticket 04, e é cluster, não VM).

## Critérios de aceite

1. `roster inventory --transport fixture` lista todos os hosts do catálogo, com estado observado.
2. Host alinhado não aparece em `roster drift`.
3. Host com kernel/hostname/pacote diferente aparece em `roster drift` e o comando sai 1.
4. O script remoto não contém verbos de escrita (`apt-get install`, `rm -rf`, `systemctl start`, `reboot`).
5. Nenhuma senha, chave PEM ou `.env` no repositório.
6. Sem SSH real, os testes passam (fixture).
