# Ticket 02 — Skill de triagem + medição

Skill de projeto: [`.cursor/skills/metacortex-triagem/`](../../.cursor/skills/metacortex-triagem/).

Nascida do fluxo em [`fluxo.md`](fluxo.md): os três chamados foram triados no cluster `kind-metacortex` pelo **mcp-server-kubernetes** em modo não destrutivo. Medição YAML das skills em [`medicao.md`](medicao.md).

| Artefato | Caminho |
|----------|---------|
| Plantio no cluster | [`cluster/plantar.sh`](cluster/plantar.sh) |
| Saída real MCP | [`chamados/`](chamados/) |
| Skill | `.cursor/skills/metacortex-triagem/SKILL.md` |
| Cliente MCP | `.cursor/skills/metacortex-triagem/scripts/triagem_mcp.py` |
| Config MCP | `.cursor/mcp.json` |
| `triar.rb` (manifesto / medição) | `.cursor/skills/metacortex-triagem/scripts/triar.rb` |

Somente leitura. Correção de YAML é a skill do Ticket 01.
