# 01 — Padrão de Manifests da Metacortex

Dor de Segurança & Compliance: o PR do time Nyx sobe um Deployment/Service que a API aceita e o Construct não tem onde aterrissar — e o que aterra ainda deixa o Service sem endpoint. O artefato passa por gerar → verificar → refinar. As iterações são parte da entrega.

## Como usar

1. Copie [`prompt.md`](prompt.md) com `etapa=gerar`, manifesto barrado + padrão + fatos da aplicação.
2. Grave a v1.
3. Rode o mesmo prompt com `etapa=verificar` e `manifesto_candidato=v1`.
4. Rode `etapa=refinar` com os achados. Repita até a verificação aceitar.
5. Sem agente, sem tool de cluster. Não aplicar no cluster — o item produz YAML.

Iterações gravadas em [`execucoes.md`](execucoes.md): v1 → verificação → v2 → verificação.

Valores usados nas execuções:

| Parâmetro | Valor |
|-----------|--------|
| `provedor` | Grok 4.6|
| `idioma` | pt-BR |
| `manifesto_barrado` | [`entradas/manifesto-barrado.yaml`](entradas/manifesto-barrado.yaml) |
| `padrao` | [`entradas/padrao.txt`](entradas/padrao.txt) |
| `aplicacao` | [`entradas/aplicacao.txt`](entradas/aplicacao.txt) |

O manifesto barrado reconstitui os “errado” do wiki (nome `NyxAPI`, namespace `production`, `:latest`, `privileged`, segredo em texto puro, probes iguais, seletor que não casa) mais o `LoadBalancer` e o `targetPort` errado. Não é um dump de cluster.

## Entrega

| Artefato | Arquivo |
|----------|---------|
| Prompt parametrizável | [`prompt.md`](prompt.md) |
| Entradas | [`entradas/`](entradas/) |
| Execução com iterações | [`execucoes.md`](execucoes.md) |
| Curadoria | [`curadoria.md`](curadoria.md) |
