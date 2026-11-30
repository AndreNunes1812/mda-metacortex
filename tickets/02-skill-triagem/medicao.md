# Medição das duas skills

Mesmo agente, mesmo wiki. O que muda é o método empacotado. Números de token/latência de modelo **não** foram coletados nesta sessão (não há trace da API). O que dá para medir de verdade está abaixo — saídas em `medicao/saidas/`.

## Skill T01 — `metacortex-manifests`

Entrada sem método: YAML v1 de `01-padrao-manifests/execucoes.md` (`medicao/t01-v1.yaml`).  
Entrada com método: `tickets/01-skill-manifests/manifests/nyx-prod/kube-news.yaml` (ficha lida do código + `verificar.rb`).

| Critério | Sem skill (v1, set/2026) | Com skill (kube-news, T01) |
|----------|--------------------------|----------------------------|
| `verificar.rb` sobe? | **não** | **sim** |
| proibido | 0 | 0 |
| obrigatório | 1 (`readOnlyRootFilesystem` sem `/tmp`) | 0 |
| recomendado | 2 (SA objeto, PDB) | 0 |
| identidade (kebab, ns, seletor, imagem interna) | já estava | já estava |
| ficha do código vs exemplo do wiki | v1 usou `/ready` `/live` da ficha antiga | `/health` e `/ready` do kube-news real |

A v1 prova o enunciado: gerador que só conserta o YAML de entrada passa identidade e escorrega no que o wiki pede **além** (emptyDir, objeto SA, PDB). A skill T01 transformou isso em script + ficha.

Trivy não foi rodado aqui. O wiki da casa já diz que a varredura não substitui a revisão — o barrado tem senha em texto puro, e o `triar.rb` aponta (3.3).

## Skill T02 — `metacortex-triagem`

Cada incidente plantado com **um** defeito. Exploratório seria: logs, exec, delete pod, `kubectl label`, `set image`. O método foram 5 comandos (kubectl) ou 1 script (YAML) e veredito de 4 linhas.

| Caso | Achados | Próximo (método) | Pior correção (bloqueada) |
|------|---------|------------------|---------------------------|
| 01 seletor | 1 | `metacortex-manifests` alinha 1.3/1.4 | label no pod / copiar `kubenews` |
| 02 OOM 24Mi | 1 | manifests sobe limit com evidência | remover limit |
| 03 tag 2.4.0 | 1 | Loom | `:latest` ou docker.io |
| barrado (sujo) | 5 | vários donos, nenhum `kubectl patch` | misturar tudo num edit |
| kube-news T01 | 0 | nada | — |

`cinco-comandos.sh`: **kubectl ausente** (exit 2). A medição de cluster ao vivo fica para quando o Construct existir nesta máquina. O método já está no script.

## Dependência T01 → T02

Sem a skill de manifests, a triagem do seletor não tem para quem encaminhar a correção *certa*. Com ela, o veredito para no nome da skill e não gera YAML na triagem.

## O que esta medição não afirma

- "2× mais barato em tokens" — não medimos tokens.
- "3× mais rápido" — não medimos relógio de modelo.
- Cluster real — Docker sim, Kubernetes não.

Afirma: com o método, os três incidentes plantados saem com causa na seção do wiki, dono da correção, e a pior correção nomeada como fora de escopo. Sem o método, o caso do seletor é o que historicamente "funciona" e fura o padrão da casa.
