# Curadoria — 01 Padrão de Manifests da Metacortex

O meta-prompt não é entregável; valem o [`prompt.md`](prompt.md) e as iterações em [`execucoes.md`](execucoes.md).

## Por que a primeira versão não é a entrega

O PR barrado é o conjunto de “errado” do wiki num único YAML: `NyxAPI` em `production`, seletor que não casa, `:latest` público, `privileged`, senha no `env.value`, as duas probes no mesmo `/health`. Um prompt que “já devolve o YAML perfeito” esconde o que a revisão da casa pede: verificação e refino. A v1 deste item é útil *porque falha* a revisão. A v2 é o artefato que sobe. As duas coisas entram na pasta.

Pular a verificação e gravar só o YAML final não fecha a entrega.

## Decisão de método

**Um prompt, três etapas (`gerar` | `verificar` | `refinar`).** O mesmo padrão da casa aplicado em loop, com a IA criticando a própria saída. Não é três contratos diferentes: é o wiki como parâmetro, não como texto colado nas regras.

Por que a v1 não nasceu já com emptyDir, SA e PDB? Porque o gerador cobre o que o manifesto barrado *mostra* (nome, seletor, imagem, privileged, secret) e escorrega no que o wiki pede *além* do YAML de entrada. Entregar o prompt endurecido *e* a v1 frouxa sem explicar essa ordem seria trapaça. A curadoria é essa ordem.

## O que a v1 errou (e por que cada erro existe)

| Achado | Por que um gerador cai nisso | O que o padrão/ficha já dizia |
|--------|------------------------------|-------------------------------|
| `readOnlyRootFilesystem` sem `/tmp` | copiou o bloco do wiki e parou | 3.2: escrita vai em emptyDir; ficha lista `/tmp` |
| Só `serviceAccountName` | o campo no Pod “parece suficiente” | 3.5: uma SA por workload — o objeto precisa existir |
| Sem PDB | resiliência do Deployment já “estava ok” | 2.5: prod com >1 réplica declara PDB |
| Rótulos só em Deploy/Service | a lista 1.3 cita esses kinds | inventário de madrugada também precisa achar SA e PDB |

Nada disso é fluxo novo. v2 não “deixa `:latest` para passar na revisão”. Residual de digest **não** virou regra.

## Frameworks usados (ferramenta, não exercício)

1. **Role / RTF** — revisor de Segurança & Compliance + tarefa por etapa + YAML ou lista de achados, nunca os dois no verificar.
2. **CO-STAR** — contexto nyx-prod, objetivo manifesto que aterra no Construct, tom de revisão, audiência o PR, response travado.
3. **Self-critique / refino iterativo** — `verificar` não reescreve; `refinar` não inventa achado.
4. **Input delimitado** — manifesto barrado, padrão e fatos da aplicação são parâmetros distintos. A ficha é a única fonte de identidade (imagem, probe, secret, time).
5. **Constraints + contrato** — proibido nomeado; fato inventado = erro; residual ≠ regra; Bloco 4 não se recita.

## Meta-prompting (resumo)

- Gere um prompt reusável que recebe manifesto barrado + padrão + fatos da aplicação.
- Etapas gerar / verificar / refinar no mesmo item.
- Não inventar digest, path de probe, secret, time.
- Não copiar segredo do YAML de entrada para o de saída.
- Registrar v1, achados, v2.

Cortes na geração: o `gerar` que recicla `/health` nas duas probes “porque o barrado já tinha”; o `verificar` que reescrevia o YAML; o `refinar` que pinava um sha256 inventado para silenciar o residual.

## O que as execuções mostraram

| Rodada | Passou a revisão? | Nota |
|--------|-------------------|------|
| v1 | não | identidade e proibidos ok; raiz só leitura sem `/tmp`; SA e PDB inexistentes |
| verificação v1 | sim (como crítica) | 4 achados, o que já estava certo também nomeado |
| v2 | sim | emptyDir, SA, PDB; zero fluxo extra; digest continua residual |
| verificação v2 | sim, com recomendado | tag `2.9.1` sem digest — a ficha não deu sha256 |

Ajustes no prompt depois do loop (antes de congelar):

- Regra 6: emptyDir é `volumes` + `volumeMounts`; SA é objeto, não só o campo.
- Regra 1: exemplo do wiki não autoriza identidade.
- Regra 2: senha do barrado não reaparece nem em comentário.
- Residual na saída de gerar/refinar — para o digest não voltar “no próximo apply”.

## Limite deste item (honesto)

O YAML não foi aplicado neste cluster. O manifesto barrado foi montado a partir dos próprios exemplos “errado” do wiki mais o `LoadBalancer` e o `targetPort` invertido — não é um dump de PR real da Nyx. Se o curso mandar o YAML oficial, ele substitui [`entradas/manifesto-barrado.yaml`](entradas/manifesto-barrado.yaml) e o prompt não muda. Também não há evidência de que a api Nyx exponha `/ready` e `/live` além da ficha: se a ficha estiver errada, a revisão está errada junto.

## Pronto

Prompt parametrizável, três etapas, v1→v2 gravadas, o que é proibido morto, a ficha como única identidade. O wiki inteiro é parâmetro; o Bloco 4 não vaza na saída.
