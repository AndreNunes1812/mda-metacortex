# Fluxo executado — Ticket 01

A skill `.cursor/skills/metacortex-manifests/` empacota **este** fluxo. Não foi escrita de cabeça.

## O que foi feito

1. Wiki da casa (recolado nesta conversa; cópia em `01-padrao-manifests/entradas/padrao.txt`).
2. Código do [kube-news](https://github.com/KubeDev/kube-news) em `main` — o projeto **não** versiona manifests.
3. Ficha em [`fichas/kube-news.txt`](fichas/kube-news.txt) só com o que o código mostra.
4. YAML em [`manifests/nyx-prod/kube-news.yaml`](manifests/nyx-prod/kube-news.yaml).
5. `ruby .cursor/skills/metacortex-manifests/scripts/verificar.rb` sobre esse YAML.

## O que o código mostrou (não o wiki de exemplo)

| Fato | Onde |
|------|------|
| Porta 8080 | `src/server.js` → `app.listen(8080)` |
| `/ready` e `/health` distintos, sem banco | `src/system-life.js` |
| `/metrics` existe e **não** é probe | `express-prom-bundle` em `server.js` |
| `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`, `DB_SSL_REQUIRE` | `src/models/post.js` |
| Versão 1.0.0 | `src/package.json` |
| Sem Dockerfile, sem digest | listagem do repo |

O wiki usa `/live` e a imagem `nyx/api:2.9.1`. Isso é exemplo da casa, não identidade do kube-news. Reciclar o exemplo teria sido o mesmo erro da v1 antiga (probes copiadas do barrado).

## O que a revisão da casa pede além do código

O gerador que só “conserta o YAML de entrada” escorrega nisto — já vimos em `01-padrao-manifests/`:

- `readOnlyRootFilesystem` sem `emptyDir` em `/tmp`
- `serviceAccountName` sem o objeto ServiceAccount
- prod sem PDB
- rótulos só em Deployment/Service

A v1 daquele item falhou nisso. Este manifesto já nasce com SA, PDB, emptyDir e os quatro rótulos em todo objeto.

## Residual (não virou regra)

- Digest sha256: o repo não publica. Tag `1.0.0` é o que o `package.json` autoriza até o Loom pinar.
- Consumo observado: requests/limits são o default da wiki, não a regra 1,5x–2x.
- Runbook: o projeto não tem URL.
- PostgreSQL e o Secret `kube-news-db` ficam fora do Git (Construct / DBA). Sem eles o pod sobe e a app não conecta — isso não autoriza versionar senha.
